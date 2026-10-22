import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class CompletionBatchTransport: MovieNightCloudWriting {
    var records: [MovieNightEventQueueKey: CompletionRecordFake] = [:]
    var gateAfterSave: CompletionAsyncGate?
    var failure: Error?
    private(set) var batches = 0
    private(set) var responses: [MovieNightResponse] = []
    private(set) var activities: [MovieNightActivityEvent] = []
    private(set) var presets: [MovieRoulettePreset] = []

    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
                     saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
                     saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
                     savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws {
        batches += 1
        if let failure { throw failure }
        for event in saveEvents {
            let key = MovieNightEventQueueKey(groupId: groupId, eventId: event.id)
            let access = records[key] ?? CompletionRecordFake()
            records[key] = access
            try await MovieNightEventCloudWriter(access: access).save(event, groupID: groupId,
                recordID: CKRecord.ID(recordName: event.id.uuidString), parent: nil)
        }
        responses.append(contentsOf: saveResponses)
        activities.append(contentsOf: saveActivity)
        presets.append(contentsOf: savePresets)
        let gate = gateAfterSave
        gateAfterSave = nil
        await gate?.wait()
    }
}

@MainActor
final class CompletionSyncProbe {
    var online = true
    var pending: [String: Int] = [:]
    var succeeded: [String] = []
    var failed: [String] = []
    var acknowledged: [MovieNightEvent] = []

    func coordinator(transport: CompletionBatchTransport, journal: MovieNightCloudDirtyJournal,
                     onACK: @escaping (MovieNightEvent) -> Void = { _ in }) -> MovieNightCloudSyncCoordinator {
        MovieNightCloudSyncCoordinator(cloudStore: transport, beginSync: {}, endSync: {},
            networkIsAvailable: { self.online }, pendingCountDidChange: { self.pending[$1] = $0 },
            batchDidSucceed: { self.succeeded.append($0) }, batchDidFail: { error, _ in self.failed.append(error.localizedDescription) },
            dirtyJournal: journal, routingIsReady: { _ in true }, automaticallySchedule: false,
            eventDidSync: { self.acknowledged.append($0); onACK($0) })
    }
}
