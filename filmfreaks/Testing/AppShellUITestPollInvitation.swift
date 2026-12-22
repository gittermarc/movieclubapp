#if DEBUG && targetEnvironment(simulator)
import Foundation

extension AppShellUITestFixture {
    static var usesOfflineInvitation: Bool {
        AppShellUITestConfiguration.acceptancePhase == "poll-invitation"
            && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
    }

    /// Keep the real receipt and journal paths. No CloudKit writer, networking
    /// or automatic delivery is available in this isolated simulator session.
    func installOfflineInvitationQueue() {
        guard Self.usesOfflineInvitation else { return }
        let journal = MovieNightCloudDirtyJournal(rootURL: AppShellUITestConfiguration.rootURL)
        let queue = MovieNightCloudSyncCoordinator(cloudStore: OfflineInvitationWriter(),
            beginSync: {}, endSync: {}, networkIsAvailable: { false },
            pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in }, batchDidFail: { _, _ in },
            dirtyJournal: journal, routingIsReady: { _ in false }, automaticallySchedule: false)
        movieNightStore.cloudSyncCoordinator = queue
        queue.restorePendingChangesFromJournal()
    }
}

private struct OfflineInvitationWriter: MovieNightCloudWriting {
    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
                     saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
                     saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
                     savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws {
        throw MovieNightPollCloudProblem.unavailable
    }
}

/// Read-only evidence. Ignore only the pre-existing question and its ballots.
/// A pending receipt must agree with the exact queue entry and projection.
@MainActor
struct AppShellUITestInvitationEvidence {
    let pollCount: Int
    let ballotCount: Int
    let recordCount: Int
    var pollID = "none"
    var resultID = "none"
    var operationID = "none"
    var queued = false

    init(_ store: MovieNightStore) {
        let group = AppShellUITestFixture.groupA
        let seed = AppShellUITestAcceptanceData.datePollID
        let polls = (store.pollsByGroup[group] ?? []).filter { $0.id != seed }
        let records = store.pollRecords.filter { $0.groupID == group && $0.pollID != seed }
        pollCount = polls.count
        ballotCount = (store.pollBallotsByGroup[group] ?? []).filter { $0.pollID != seed }.count
        recordCount = records.count
        guard polls.count == 1, let poll = polls.first,
              records.count == 1, let record = records.first,
              case .create(let submitted) = record.command.mutation,
              submitted == poll, record.poll == poll, record.id == poll.revision else { return }
        pollID = poll.id.uuidString
        resultID = poll.resultEventID.uuidString
        operationID = record.id.uuidString
        let entries = store.cloudSyncCoordinator?.pendingPollSaves.values.filter { $0.groupID == group }
        queued = record.cloudPending && entries?.count == 1 && entries?.first?.records == [record]
    }
}
#endif
