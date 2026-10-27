import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderReconcilerEvidenceTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test func restartConfirmsActualPendingWithoutInventingSuccessfulAdd() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(engine.state.confirmedPending == [request])
        #expect(engine.state.successfulAdds.isEmpty)
        #expect(engine.state.pendingObservedAt == Support.now)
        #expect(engine.state.phase == .synchronized)
    }

    @Test func lostAddAcknowledgementIsRecoveredByActualPendingRead() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.loseAddAcknowledgement = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(engine.state.successfulAdds.isEmpty)
        #expect(engine.state.confirmedPending == plan.requests)
        #expect(engine.state.phase == .synchronized)
        #expect(!engine.state.issues.isEmpty)
    }

    @Test func failedReadbackRetainsErrorWhileSecondReadConfirmsTheSystem() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.failPendingCalls = [2]
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(engine.state.successfulAdds.count == 1)
        #expect(engine.state.confirmedPending == plan.requests)
        #expect(!engine.state.issues.isEmpty)
    }

    @Test func voidSuccessfulAddWithoutPendingNeverBecomesScheduledAndStopsAtTwoAttempts() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.dropAdds = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 2)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .failed)
        #expect(!engine.state.issues.isEmpty)
    }

    @Test func rejectedAddsRemainVisibleAndCannotLoopWithoutAnExternalTrigger() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.rejectAdds = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 2)
        #expect(engine.state.successfulAdds.isEmpty)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .failed)
    }

    @Test func foreignAndActivityPendingAndDeliveredRequestsRemainExactlyUnchanged() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        let foreign = MovieNightNotificationPending(id: "foreign-request", request: nil)
        let activity = MovieNightNotificationPending(id: "ff.act.group.activity", request: nil)
        let unknown = MovieNightNotificationPending(id: MovieNightReminderNamespace.prefix + "future-payload", request: nil)
        client.pendingValues = [foreign.id: foreign, activity.id: activity, unknown.id: unknown,
            request.id: MovieNightNotificationPending(id: request.id, request: request)]
        client.deliveredValues = client.pendingValues
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in MovieNightReminderPlan(choices: [], requests: [], outcomes: []) })
        await engine.waitUntilIdle()
        #expect(client.pendingValues == [foreign.id: foreign, activity.id: activity, unknown.id: unknown])
        #expect(client.deliveredValues == [foreign.id: foreign, activity.id: activity, unknown.id: unknown])
        #expect(client.maximumActiveMutations == 1)
    }

    @Test func actualPendingForeignCountControlsCapacityAndDeferredWishesStayInThePlan() async throws {
        let event = try Support.established(Support.event())
        let choice = Support.choice(event)
        let source = Support.source(event)
        let client = MovieNightReminderSystemFake()
        for index in 0..<32 {
            let id = "ff.act.\(index)"
            client.pendingValues[id] = MovieNightNotificationPending(id: id, request: nil)
        }
        let original = client.pendingValues
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { foreign in
            try MovieNightReminderPlanner(now: Support.now).plan(choices: [choice],
                sources: [choice.key: source], nonOwnedPendingCount: foreign)
        })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(client.pendingValues == original)
        #expect(engine.state.plan?.choices.count == 1)
        #expect(engine.state.plan?.outcomes.first?.deferredByCapacity == true)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .blocked)
    }

    @Test func unknownPendingWithDesiredIDIsNeverReplaced() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        let unknown = MovieNightNotificationPending(id: request.id, request: nil)
        client.pendingValues[unknown.id] = unknown
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(client.pendingValues == [unknown.id: unknown])
        #expect(engine.state.phase == .failed)
        #expect(engine.state.confirmedPending.isEmpty)
    }

    @Test func foreignBudgetChangeDuringAddIsReplannedFromVerifiedInventory() async throws {
        let event = try Support.established(Support.event())
        let choice = Support.choice(event)
        let source = Support.source(event)
        let client = MovieNightReminderSystemFake()
        for index in 0..<31 {
            let id = "ff.act.\(index)"
            client.pendingValues[id] = MovieNightNotificationPending(id: id, request: nil)
        }
        client.foreignAfterAdd = MovieNightNotificationPending(id: "ff.act.final", request: nil)
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { foreign in
            try MovieNightReminderPlanner(now: Support.now).plan(choices: [choice],
                sources: [choice.key: source], nonOwnedPendingCount: foreign)
        })
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(client.pendingValues.count == 32)
        #expect(client.pendingValues.keys.allSatisfy { $0.hasPrefix("ff.act.") })
        #expect(engine.state.plan?.outcomes.first?.deferredByCapacity == true)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .blocked)
    }

    @Test func pastFireDateCannotGenerateAnImmediateOrSuccessfulRequest() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let past = MovieNightReminderRequest(payload: request.payload, fireDate: Support.now,
            message: request.message)
        let stale = MovieNightReminderPlan(choices: plan.choices, requests: [past], outcomes: plan.outcomes)
        let client = MovieNightReminderSystemFake()
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in stale })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.phase == .blocked)
        #expect(engine.state.successfulAdds.isEmpty)
        #expect(!engine.state.issues.isEmpty)
    }

    @Test func settingsFailureIsDifferentFromDenialAndPreservesKnownSystemRequests() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        client.failSettings = true
        let before = client.pendingValues
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.pendingValues == before)
        #expect(engine.state.authorization == nil)
        #expect(engine.state.phase == .blocked)
        #expect(client.addCount == 0)
        client.failSettings = false
        client.authorization = .denied
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.authorization == .denied)
        #expect(engine.state.phase == .blocked)
    }

    @Test func unknownStorageBlocksAndRemovesOwnedRequestsButDoesNotClaimAnEmptyWish() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in nil })
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.plan == nil)
        #expect(engine.state.phase == .blocked)
        #expect(!engine.state.issues.isEmpty)
    }

    @Test func settingsFailureCannotPreventAnExplicitOffFromRemovingAnOldRequest() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        client.failSettings = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in MovieNightReminderPlan(choices: [], requests: [], outcomes: []) })
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(client.addCount == 0)
        #expect(engine.state.phase == .blocked)
    }

    @Test func failedInitialSystemReadNeverTreatsTheSystemAsEmpty() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        client.failPendingCalls = [1]
        let before = client.pendingValues
        var prepares = 0
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in prepares += 1; return plan })
        await engine.waitUntilIdle()
        #expect(client.pendingValues == before)
        #expect(prepares == 0)
        #expect(client.addCount == 0)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .failed)
    }

    private func makePlan() throws -> MovieNightReminderPlan {
        let event = try Support.established(Support.event())
        return try Support.plan(Support.choice(event), source: Support.source(event))
    }
}
