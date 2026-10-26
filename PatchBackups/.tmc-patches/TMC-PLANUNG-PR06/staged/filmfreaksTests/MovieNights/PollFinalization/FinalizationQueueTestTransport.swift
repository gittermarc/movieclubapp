import Foundation
@testable import filmfreaks

@MainActor
final class FinalizationQueueTestTransport: MovieNightCloudWriting, MovieNightPollFinalizationCloudWriting {
    var source: MovieNightPollFinalizationSource?
    var deliveryGate: SnapshotBuildTestGate?
    private(set) var delivered: [MovieNightPollFinalizationPlan] = []
    private(set) var ordinaryBatchCount = 0

    func readFinalizationSource(groupID: String, pollID: UUID,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPollFinalizationSource {
        guard isCurrent(), let source, source.poll.groupId == groupID, source.poll.id == pollID else {
            throw MovieNightPollError.invalidContext
        }
        return source
    }

    func claimFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
        return try plan.claimedPoll
    }

    func checkFinalizationTarget(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
    }

    func deliverFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
        delivered.append(plan)
        let gate = deliveryGate
        deliveryGate = nil
        await gate?.wait()
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
        return try plan.resolvedPoll(deliveryAttemptID: nil)
    }

    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
        saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
        saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
        savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws {
        ordinaryBatchCount += 1
    }
}

@MainActor
enum FinalizationQueueTestSupport {
    static func seedAccepted(_ f: CompletionWorkflowFixture) async throws -> MovieNightPollFinalizationPlan {
        let poll = try await PollFinalizationTestSupport.seed(f)
        let option = try PollFinalizationTestSupport.option(poll)
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: [], now: PollFinalizationTestSupport.now)
        _ = try await f.local.commitFinalizationIntent(plan,
            activationID: f.movies.ratingWriteContext.activationID,
            profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
        let claim = try plan.claimedPoll
        _ = try await f.local.acceptFinalizationClaim(plan, poll: claim, permit: MovieNightCompletionPermit())
        let receipt = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
            permit: MovieNightCompletionPermit())
        f.nights.publishFinalization(receipt)
        return plan
    }

    static func queue(_ f: CompletionWorkflowFixture, transport: FinalizationQueueTestTransport)
        -> MovieNightCloudSyncCoordinator {
        let queue = MovieNightCloudSyncCoordinator(cloudStore: transport, beginSync: {}, endSync: {},
            networkIsAvailable: { true }, pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in },
            batchDidFail: { _, _ in }, dirtyJournal: f.nightJournal, routingIsReady: { _ in true },
            automaticallySchedule: false)
        queue.finalizationAdmission = { plan in
            guard plan.groupID == f.group, plan.actorID == f.users.selectedUser?.id else {
                throw MovieNightPollError.invalidContext
            }
            let authority = f.planningAuthority()
            try await authority.verifyAccess()
            return authority
        }
        queue.finalizationDidSync = { plan, poll, authority in
            try await f.nights.acknowledgePollFinalization(plan, poll: poll, authority: authority)
        }
        return queue
    }
}
