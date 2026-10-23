import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class PlanningCloudTransport: MovieNightCloudWriting {
    var records: [MovieNightEventQueueKey: CompletionRecordFake] = [:]
    var responses: [String: MovieNightResponse] = [:]
    var activities: [UUID: MovieNightActivityEvent] = [:]
    var afterEvent: SnapshotBuildTestGate?
    var afterResponse: SnapshotBuildTestGate?
    var failure: Error?
    private(set) var planningSaves = 0
    private(set) var batches = 0

    func seed(_ event: MovieNightEvent) async throws {
        let access = CompletionRecordFake()
        try await MovieNightEventCloudWriter(access: access).save(event, groupID: event.groupId,
            recordID: CKRecord.ID(recordName: event.id.uuidString), parent: nil)
        records[MovieNightEventQueueKey(groupId: event.groupId, eventId: event.id)] = access
    }

    func savePlanningChanges(_ records: [MovieNightPlanningRecord], finalEvent: MovieNightEvent,
                             creation: MovieNightEvent?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        if let failure { throw failure }
        planningSaves += 1
        let key = MovieNightEventQueueKey(groupId: finalEvent.groupId, eventId: finalEvent.id)
        let access = self.records[key] ?? CompletionRecordFake()
        self.records[key] = access
        try await MovieNightEventCloudWriter(access: access).savePlanning(records, finalEvent: finalEvent,
            creation: creation, recordID: CKRecord.ID(recordName: finalEvent.id.uuidString), parent: nil, isCurrent: isCurrent)
        let gate = afterEvent
        afterEvent = nil
        await gate?.wait()
    }

    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
                     saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
                     saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
                     savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws {
        if let failure { throw failure }
        batches += 1
        for event in saveEvents {
            let key = MovieNightEventQueueKey(groupId: groupId, eventId: event.id)
            let access = records[key] ?? CompletionRecordFake()
            records[key] = access
            try await MovieNightEventCloudWriter(access: access).save(event, groupID: groupId,
                recordID: CKRecord.ID(recordName: event.id.uuidString), parent: nil)
        }
        for response in saveResponses { responses[groupId + "/" + response.id] = response }
        for activity in saveActivity { activities[activity.id] = activity }
        if !saveResponses.isEmpty {
            let gate = afterResponse
            afterResponse = nil
            await gate?.wait()
        }
    }
}

@MainActor
func installPlanningTestQueue(_ f: CompletionWorkflowFixture, transport: PlanningCloudTransport,
                              target: MovieNightStore? = nil, journal: MovieNightCloudDirtyJournal? = nil) -> MovieNightCloudSyncCoordinator {
    let nights = target ?? f.nights!
    let coordinator = MovieNightCloudSyncCoordinator(cloudStore: transport, beginSync: {}, endSync: {},
        networkIsAvailable: { true }, pendingCountDidChange: { [weak nights] in nights?.applyPendingCount($0, forGroupId: $1) },
        batchDidSucceed: { [weak nights] in nights?.markCloudSyncSuccess(forGroupId: $0) },
        batchDidFail: { [weak nights] in nights?.markCloudSyncFailure($0, forGroupId: $1) },
        dirtyJournal: journal ?? f.nightJournal, routingIsReady: { _ in true }, automaticallySchedule: false,
        eventDidSync: { [weak nights] in nights?.acknowledgeCompletion($0) },
        planningDidSync: { [weak nights] in nights?.acknowledgePlanning($0) })
    coordinator.planningAdmission = { [weak f, weak nights] records in
        guard let f, let nights, nights.isLoaded,
              records.allSatisfy({ record in nights.planningRecords.contains { $0.id == record.id && $0.sourceRemoved != true } })
        else { throw MovieNightPlanningError.invalidContext }
        let authority = f.planningAuthority(nights: nights)
        try await authority.verifyAccess()
        return authority
    }
    nights.cloudSyncCoordinator = coordinator
    return coordinator
}
