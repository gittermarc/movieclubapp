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
/// The publication and the optional chain of own answers must each agree
/// with the exact queue entry and the currently displayed projection.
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
        let ballots = (store.pollBallotsByGroup[group] ?? []).filter { $0.pollID != seed }
        ballotCount = ballots.count
        recordCount = records.count
        guard polls.count == 1, let poll = polls.first,
              let record = records.first,
              case .create(let submitted) = record.command.mutation,
              submitted == poll, record.poll == poll, record.id == poll.revision else { return }
        pollID = poll.id.uuidString
        resultID = poll.resultEventID.uuidString
        operationID = record.id.uuidString
        let answers = Array(records.dropFirst())
        var previous: MovieNightPollBallot?
        for answer in answers {
            guard case .ballot(let question, let baseline, let replacement) = answer.command.mutation,
                  question == poll, baseline == previous, replacement == answer.ballot,
                  answer.actorID == record.actorID, replacement.memberID == record.actorID,
                  replacement.revision == answer.id else { return }
            previous = replacement
        }
        let projected = previous.map { [$0] } ?? []
        guard ballots == projected,
              let entries = store.cloudSyncCoordinator?.pendingPollSaves.values.filter({ $0.groupID == group }),
              entries.count == (answers.isEmpty ? 1 : 2),
              entries.contains(where: { $0.records == [record] }) else { return }
        queued = records.allSatisfy(\.cloudPending)
            && (answers.isEmpty || entries.contains { $0.records == answers })
    }
}
#endif
