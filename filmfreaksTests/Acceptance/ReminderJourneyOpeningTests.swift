import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ReminderJourneyOpeningTests {
    @Test(arguments: [false, true])
    func warmAndEarlyResponsesNeedTheOriginalAddAndAFreshDomainPass(restart: Bool) async throws {
        try await withReminderJourney { f in
            let receipts = try f.owner.openingReceipts.snapshot()
            let choiceID = f.request.payload.choiceID
            let generation = f.request.payload.scheduleGeneration
            if restart {
                try await f.restart(earlyTap: true)
                let origin = try #require(f.inbox.nextRequest?.personalReminder)
                #expect(f.owner.openingCheck(origin) == .ready)
                #expect(f.owner.openingCheck(origin, requireCurrentTarget: true) != .ready)
                #expect(f.process.members.requests.isEmpty && f.process.nightReader.changesRequests.isEmpty)
            } else {
                try f.tap()
            }
            let reads = f.process.members.requests.count
            let nightReads = f.process.nightReader.changesRequests.count
            let delivery = try ReminderPushHandoff(f)
            let origin = try #require(delivery.request.personalReminder)
            #expect(origin.requestID == f.request.id && origin.payload == f.request.payload)
            #expect(origin.payload.recipientID == f.member.id && delivery.request.reviewerID == nil)
            try f.tap()
            #expect(f.inbox.pendingCount == 1)
            try await delivery.finish()
            #expect(f.failure == nil && f.opened == [f.event.id])
            let target = AppMovieNightSelection(eventID: f.event.id, context: f.movies.ratingWriteContext)
            #expect(f.navigation.clubPath == [.movieNight(target)])
            #expect(f.process.members.requests.count == reads + 1)
            #expect(f.process.nightReader.changesRequests.count == nightReads + 1)
            #expect(f.owner.openingCheck(origin, requireCurrentTarget: true) == .ready)
            let loaded = try f.owner.preferences.snapshot()
            #expect(loaded.first?.choiceID == choiceID && loaded.first?.generation == generation)
            #expect(loaded.first?.evidence?.state == .leadElapsed)
            let after = try f.owner.openingReceipts.snapshot()
            #expect(after == receipts && f.client.addCount == 1)
            try f.tap()
            #expect(f.inbox.pendingCount == 0 && f.opened.count == 1)
        }
    }

    @Test func aSystemSlotWithoutAnAcknowledgedAddCannotAuthorizeAColdTap() async throws {
        try await withReminderJourney(loseAddAcknowledgement: true) { f in
            #expect(f.owner.reconciler.state.confirmedPending == [f.request])
            try await f.restart(earlyTap: true)
            let route = try ReminderPushHandoff(f)
            try await route.finish()
            #expect(f.failure == MovieNightReminderOpeningVerifier.obsoleteMessage)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            #expect(f.process.members.requests.isEmpty && f.process.nightReader.changesRequests.isEmpty)
            #expect(f.client.addCount == 1 && f.inbox.pendingCount == 0)
        }
    }

    @Test func aNamesakeCannotUseTheReceiptOrChangeProfileByTapping() async throws {
        try await withReminderJourney { f in
            f.users.selectedUser = f.namesake
            let original = f.movies.ratingWriteContext
            try f.tap()
            let route = try ReminderPushHandoff(f)
            try await route.finish()
            let session = try #require(f.session)
            #expect(f.failure != nil && session.needsProfileSelection)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            #expect(f.movies.ratingWriteContext == original && f.users.selectedUser?.id == f.namesake.id)
            let selected = SelectedUserSelectionStore.selectedUserId(groupId: f.group, defaults: f.resources.defaults)
            #expect(selected == f.namesake.id)
            let choices = try f.owner.preferences.snapshot()
            #expect(choices.map(\.key) == [f.key] && choices.first?.endReason == nil)
        }
    }

    @Test func thePushRefreshCanRefuteAnInitiallyValidRecipientDespiteAPreservedCache() async throws {
        try await withReminderJourney { f in
            try f.tap()
            let origin = try #require(f.inbox.nextRequest?.personalReminder)
            #expect(f.owner.openingCheck(origin, requireCurrentTarget: true) == .ready)
            let reads = f.process.members.requests.count
            f.process.members.immediateMembers = []
            let route = try ReminderPushHandoff(f)
            try await route.finish()
            #expect(f.process.members.requests.count == reads + 1)
            #expect(f.users.users.contains { $0.id == f.member.id })
            let choices = try f.owner.preferences.snapshot()
            #expect(choices.first?.endReason == .membershipLost)
            #expect(f.failure == MovieNightReminderOpeningVerifier.obsoleteMessage)
            #expect(f.opened.isEmpty && f.navigation.clubPath.isEmpty)
            #expect(f.inbox.pendingCount == 0 && !f.inbox.deliveryPaused)
        }
    }
}

@MainActor
func withReminderJourney(loseAddAcknowledgement: Bool = false,
                         _ body: @MainActor (ReminderJourneyFixture) async throws -> Void) async throws {
    let f = try await ReminderJourneyFixture(loseAddAcknowledgement: loseAddAcknowledgement)
    do { try await body(f) }
    catch {
        await f.cleanup()
        throw error
    }
    await f.cleanup()
}
