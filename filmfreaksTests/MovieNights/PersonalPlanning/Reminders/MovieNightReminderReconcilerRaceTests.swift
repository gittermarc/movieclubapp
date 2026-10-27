import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderReconcilerRaceTests {
    private typealias Support = MovieNightReminderPlannerTestSupport
    private let empty = MovieNightReminderPlan(choices: [], requests: [], outcomes: [])

    @Test func oldAddCompletesAfterOffAndIsCompensatedBeforeIdle() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.holdNextAdd = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await client.waitForHeldAdd()
        engine.request(prepare: { _ in empty })
        #expect(client.activeMutations == 1)
        client.finishAdd()
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(client.addCount == 1)
        #expect(client.removeCount == 1)
        #expect(client.maximumActiveMutations == 1)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.successfulAdds.isEmpty)
    }

    @Test func oldHeldAddThenNewTermReplacesTheSameLogicalRequest() async throws {
        let event = try Support.established(Support.event())
        let original = try Support.plan(Support.choice(event), source: Support.source(event))
        let moved = try Support.established(Support.moved(event,
            start: event.proposedStart.addingTimeInterval(3_600)))
        let choice = try #require(original.choices.first)
        let changed = try Support.plan(choice, source: Support.source(moved))
        let old = try #require(original.requests.first)
        let newer = try #require(changed.requests.first)
        #expect(old.id == newer.id)
        #expect(old.payload.scheduleGeneration != newer.payload.scheduleGeneration)
        let client = MovieNightReminderSystemFake()
        client.holdNextAdd = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in original })
        await client.waitForHeldAdd()
        engine.request(prepare: { _ in changed })
        client.finishAdd()
        await engine.waitUntilIdle()
        #expect(client.pendingValues.count == 1)
        #expect(client.pendingValues[newer.id]?.request == newer)
        #expect(client.addCount == 2)
        #expect(client.maximumActiveMutations == 1)
        #expect(engine.state.confirmedPending == [newer])
    }

    @Test func heldOldRemoveFinishesBeforeNewRequestUsingSameIDIsAdded() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        client.holdNextRemove = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in empty })
        await client.waitForHeldRemove()
        engine.request(prepare: { _ in plan })
        #expect(client.addCount == 0)
        client.finishRemove()
        await engine.waitUntilIdle()
        #expect(client.pendingValues[request.id]?.request == request)
        #expect(client.maximumActiveMutations == 1)
        #expect(client.addCount == 1)
    }

    @Test func manyWindowsAndTriggersShareOneMutationAndOneMergedFollowup() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.holdNextAdd = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await client.waitForHeldAdd()
        for _ in 0..<30 { engine.request(prepare: { _ in plan }) }
        client.finishAdd()
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(client.maximumActiveMutations == 1)
        #expect(client.pendingValues.count == 1)
        #expect(engine.state.phase == .synchronized)
    }

    @Test func accountPauseAfterHeldAddRemovesRequestsWithoutLosingDurablePlan() async throws {
        let plan = try makePlan()
        let client = MovieNightReminderSystemFake()
        client.holdNextAdd = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in plan })
        await client.waitForHeldAdd()
        engine.request(prepare: { _ in plan }, allowsScheduling: false)
        client.finishAdd()
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.plan == plan)
        #expect(engine.state.phase == .blocked)
        #expect(client.maximumActiveMutations == 1)
    }

    @Test func unconfirmedRemovalBlocksNewSameIDAddsUntilActualAbsenceIsRead() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        client.unconfirmedRemove = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in empty })
        await engine.waitUntilIdle()
        #expect(engine.state.phase == .failed)
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(engine.state.phase == .failed)
        // This is the actual late OS effect of the earlier removal, not merely
        // a completion token or a cooperative cancellation acknowledgement.
        client.pendingValues.removeValue(forKey: request.id)
        client.unconfirmedRemove = false
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(client.pendingValues[request.id]?.request == request)
        #expect(engine.state.phase == .synchronized)
    }

    @Test func fireDatePassingDuringHeldAddCannotPublishAFalsePendingSuccess() async throws {
        let plan = try makePlan()
        let request = try #require(plan.requests.first)
        var clock = Support.now
        let client = MovieNightReminderSystemFake()
        client.holdNextAdd = true
        let engine = MovieNightReminderReconciler(client: client, now: { clock })
        engine.request(prepare: { _ in plan })
        await client.waitForHeldAdd()
        clock = request.fireDate.addingTimeInterval(1)
        client.finishAdd()
        await engine.waitUntilIdle()
        #expect(client.addCount == 1)
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .blocked)
    }

    @Test func unresolvedOldRemovalBlocksDifferentIDAddsAndCannotExceedTheAppBudget() async throws {
        let old = try makePlan()
        let newer = try makePlan()
        let oldRequest = try #require(old.requests.first)
        let newRequest = try #require(newer.requests.first)
        #expect(oldRequest.id != newRequest.id)
        let client = MovieNightReminderSystemFake()
        client.pendingValues[oldRequest.id] = MovieNightNotificationPending(id: oldRequest.id, request: oldRequest)
        client.unconfirmedRemove = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in newer })
        await engine.waitUntilIdle()
        #expect(client.addCount == 0)
        #expect(client.pendingValues.count == 1)
        #expect(client.pendingValues[newRequest.id] == nil)
        #expect(engine.state.phase == .failed)
    }

    @Test func failedReplacementCannotLeaveAnOlderContradictoryTermPending() async throws {
        let event = try Support.established(Support.event())
        let oldPlan = try Support.plan(Support.choice(event), source: Support.source(event))
        let oldRequest = try #require(oldPlan.requests.first)
        let moved = try Support.established(Support.moved(event,
            start: event.proposedStart.addingTimeInterval(3_600)))
        let choice = try #require(oldPlan.choices.first)
        let newer = try Support.plan(choice, source: Support.source(moved))
        let client = MovieNightReminderSystemFake()
        client.pendingValues[oldRequest.id] = MovieNightNotificationPending(id: oldRequest.id, request: oldRequest)
        client.rejectAdds = true
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now })
        engine.request(prepare: { _ in newer })
        await engine.waitUntilIdle()
        #expect(client.pendingValues.isEmpty)
        #expect(engine.state.confirmedPending.isEmpty)
        #expect(engine.state.phase == .failed)
    }

    private func makePlan() throws -> MovieNightReminderPlan {
        let event = try Support.established(Support.event())
        return try Support.plan(Support.choice(event), source: Support.source(event))
    }
}
