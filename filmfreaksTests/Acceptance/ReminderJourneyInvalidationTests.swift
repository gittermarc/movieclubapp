import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ReminderJourneyInvalidationTests {
    @Test func aReclaimedOpeningCannotOutliveAGroupRoundTrip() async throws {
        try await withReminderJourney { f in
            let original = f.movies.ratingWriteContext
            try f.tap()
            let claimed = try f.claim()
            let lease = try #require(f.session)
            #expect(lease.check(.beforeResolution) == nil)
            f.inbox.release(windowID: f.windowID)
            let other = GroupDiscoveryTestFixtures.context(id: UUID().uuidString, name: "Zweiter Club")
            f.activate(other)
            #expect(f.movies.currentGroupId == other.id && f.users.currentGroupId == other.id)
            #expect(f.users.selectedUser == nil)
            f.activate(f.route)
            #expect(f.movies.ratingWriteContext != original && f.movies.currentGroupId == f.group)
            #expect(f.users.selectedUser?.id == f.member.id)
            let retry = try ReminderPushHandoff(f)
            #expect(retry.request == claimed && f.session === lease)
            try await retry.finish()
            #expect(lease.isRetired && f.failure != nil)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            let choices = try f.owner.preferences.snapshot()
            #expect(choices.first?.choiceID == f.request.payload.choiceID && choices.first?.endReason == nil)
            #expect(f.inbox.pendingCount == 0 && !f.inbox.deliveryPaused)
        }
    }

    @Test func aLaterTermReusesTheSlotButNeverTheOldDeliveryAuthority() async throws {
        try await withReminderJourney { f in
            let change = MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3_600), requestedAt: f.now)
            let changed = await f.nights.apply(change, authority: f.process.authority())
            try #require(changed == .confirmed(change.operationID))
            let moved = try #require(f.nights.events(for: f.group).first { $0.id == f.event.id })
            let establish = MovieNightEventChange(baseline: moved, scheduling: .establish, requestedAt: f.now)
            let scheduled = await f.nights.establish(establish, authority: f.process.authority())
            try #require(scheduled == .confirmed(establish.operationID))
            await f.owner.reconciler.waitUntilIdle()
            let replacement = try #require(f.client.pendingValues[f.request.id]?.request)
            #expect(replacement.payload.choiceID == f.request.payload.choiceID)
            #expect(replacement.payload.term != f.request.payload.term)
            #expect(replacement.payload.scheduleGeneration > f.request.payload.scheduleGeneration)
            let receipts = try f.owner.openingReceipts.snapshot()
            #expect(receipts.map(\.payload) == [replacement.payload])
            try f.tap()
            let stale = try ReminderPushHandoff(f)
            try await stale.finish()
            #expect(f.failure == MovieNightReminderOpeningVerifier.obsoleteMessage)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            #expect(f.inbox.pendingCount == 0 && !f.inbox.deliveryPaused)

            try f.tapReplacement(replacement)
            let current = try ReminderPushHandoff(f)
            #expect(current.request.id != stale.request.id)
            #expect(current.request.personalReminder?.payload == replacement.payload)
            try f.tap()
            #expect(f.inbox.pendingCount == 1)
            try await current.verifySingleOpening(in: f)
        }
    }

    @Test func completionEndsTheChoiceEvenWhenItsOriginalReceiptSurvivesRestart() async throws {
        try await withReminderJourney { f in
            f.clock.now = f.event.proposedStart.addingTimeInterval(3_600)
            let groups = f.groups
            let completion = MovieNightCompletionCoordinator(movieStore: f.movies, userStore: f.users,
                movieNightStore: f.nights, journal: MovieNightCompletionWorkflowJournal(rootURL: f.resources.rootURL),
                handoffs: f.inbox.handoffs,
                authorization: { MovieNightCompletionLiveAccess.ticket(context: $0, groups: groups) },
                verifyWriteAccess: { context in
                    let id = try #require(context.groupId)
                    _ = try await groups.resolveAccessiblePushGroup(id)
                }, now: { [clock = f.clock] in clock.now })
            let request = try completion.prepare(eventID: f.event.id, movieID: nil, watchedDate: f.event.proposedStart)
            let result = await completion.complete(request)
            try #require(result.isLocallyComplete)
            try await f.restart(earlyTap: true)
            let choices = try f.owner.preferences.snapshot()
            let receipts = try f.owner.openingReceipts.snapshot()
            #expect(choices.first?.endReason == .completed)
            #expect(receipts.map(\.payload) == [f.request.payload])
            #expect(f.nights.events(for: f.group).first?.completion == request.intent.completion)
            let stale = try ReminderPushHandoff(f)
            try await stale.finish()
            #expect(f.failure == MovieNightReminderOpeningVerifier.obsoleteMessage)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            #expect(f.client.pendingValues.isEmpty && f.inbox.pendingCount == 0)
        }
    }
}
