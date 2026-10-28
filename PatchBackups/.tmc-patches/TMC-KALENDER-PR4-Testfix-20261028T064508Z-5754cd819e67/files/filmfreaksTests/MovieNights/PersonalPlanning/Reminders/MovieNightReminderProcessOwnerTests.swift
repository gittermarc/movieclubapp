import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderProcessOwnerTests {
    @Test func startupCacheWithoutMatchingReadProofNeverSchedules() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            await r.waitUntilIdle()

            #expect(r.client.pendingValues.isEmpty)
            #expect(r.client.addCount == 0)
            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == nil)
            #expect(choice.evidence?.state == .notLoaded)
        }
    }

    @Test func matchingDomainProofSchedulesAndLocalAnswerChangesPauseAndResume() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            let original = try #require(r.client.pendingValues.values.first?.request)
            #expect(original.payload.recipientID == f.member.id)
            #expect(original.fireDate == r.event.proposedStart.addingTimeInterval(-7_200))

            f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.declined,
                event: r.event, userID: f.member.id)]
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            let pausedSnapshot = try r.preferences.snapshot()
            let paused = try #require(pausedSnapshot.first)
            #expect(paused.evidence?.state == .declined)
            #expect(paused.endReason == nil)

            f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.accepted,
                event: r.event, userID: f.member.id)]
            await r.waitUntilIdle()
            let resumed = try #require(r.client.pendingValues.values.first?.request)
            #expect(resumed.id == original.id)
            #expect(resumed.payload.scheduleGeneration > original.payload.scheduleGeneration)
        }
    }

    @Test func aFailedNightReadIsNotClearedByAnIndependentMemberSuccess() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.count == 1)

            r.owner.receive(.nightReadFailed(groupID: f.group))
            r.confirmMembers()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            let blockedSnapshot = try r.preferences.snapshot()
            let blocked = try #require(blockedSnapshot.first)
            #expect(blocked.endReason == nil)
            #expect(blocked.evidence?.state == .temporary)

            r.confirmNight()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.count == 1)
        }
    }

    @Test func localCancelAndReopenInOneTurnPermanentlyEndsTheChoice() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            var cancelled = r.event
            cancelled.status = .cancelled

            f.nights.eventsByGroup[f.group] = [cancelled]
            f.nights.eventsByGroup[f.group] = [r.event]
            await r.waitUntilIdle()

            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == .cancelled)
            #expect(r.client.pendingValues.isEmpty)
        }
    }

    @Test(arguments: [false, true])
    func explicitLocalCancelDuringAReadCannotBeHiddenByReopening(failedMemberRead: Bool) async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            var cancelled = r.event
            cancelled.status = .cancelled
            if failedMemberRead { r.owner.receive(.memberReadFailed(groupID: f.group)) }
            f.nights.isRefreshingFromCloud = true
            f.nights.eventsByGroup[f.group] = [cancelled]
            r.owner.receive(.localEventChanged(groupID: f.group, eventID: r.event.id))
            f.nights.eventsByGroup[f.group] = [r.event]
            f.nights.isRefreshingFromCloud = false
            r.confirmSources()
            await r.waitUntilIdle()

            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == .cancelled)
            #expect(r.client.pendingValues.isEmpty)
        }
    }

    @Test func confirmedMembershipLossAndReturnCannotReactivateAnEndedChoice() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()

            r.confirmMembers(ids: [])
            r.confirmMembers()
            await r.waitUntilIdle()

            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == .membershipLost)
            #expect(r.client.pendingValues.isEmpty)
            #expect(f.users.users.contains { $0.id == f.member.id })
        }
    }

    @Test func confirmedGroupDepartureSurvivesImmediateAccessReturn() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()

            r.groups.reminderAccessDidEnd?(f.group)
            r.owner.receiveDiscovery(r.groups.discovery)
            r.confirmSources()
            await r.waitUntilIdle()

            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == .groupAccessLost)
            #expect(r.client.pendingValues.isEmpty)
        }
    }
}
