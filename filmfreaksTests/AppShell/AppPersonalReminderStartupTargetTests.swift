import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPersonalReminderStartupTargetTests {
    @Test(arguments: [false, true])
    func coldReminderWaitsForLocalLoadRealSplashCompletionAndQuickstartDismiss(localLoadFinishesFirst: Bool) throws {
        let inbox = AppPushInbox(), first = UUID(), second = UUID()
        let animation = AppStartupPresentationTestAnimation()
        let startup = animation.makePresentation(), quickstart = AppQuickStartCoordinator()
        let context = try origin()
        let request = try #require(inbox.enqueuePersonalReminder(context))
        var localLoaded = false
        var hasSeenQuickstart = false
        let canProcess: () -> Bool = {
            localLoaded && startup.isReleased && hasSeenQuickstart && quickstart.owner == nil
        }

        #expect(inbox.claim(windowID: first, isReady: canProcess()) == nil)
        startup.shellDidMount(windowID: first, reduceMotion: false)
        startup.shellDidMount(windowID: second, reduceMotion: false)
        #expect(startup.opacity == 0 && !startup.isReleased)
        localLoaded = localLoadFinishesFirst
        #expect(inbox.claim(windowID: second, isReady: canProcess()) == nil)

        animation.complete()
        #expect(startup.isReleased)
        #expect(inbox.claim(windowID: first, isReady: canProcess()) == nil)
        #expect(quickstart.claim(windowID: first, hasSeenQuickStart: hasSeenQuickstart))
        #expect(!quickstart.claim(windowID: second, hasSeenQuickStart: hasSeenQuickstart))
        hasSeenQuickstart = true
        #expect(inbox.claim(windowID: first, isReady: canProcess()) == nil)
        #expect(inbox.claim(windowID: second, isReady: canProcess()) == nil)
        #expect(inbox.pendingCount == 1)

        // Finishing the guide requests dismissal. The existing root sheet's
        // actual onDismiss callback is the only owner-release boundary.
        let rootSheetDidDismiss: () -> Void = { quickstart.release(windowID: first) }
        #expect(quickstart.owner == first)
        rootSheetDidDismiss()
        #expect(quickstart.owner == nil)
        if !localLoadFinishesFirst {
            #expect(inbox.claim(windowID: second, isReady: canProcess()) == nil)
            #expect(inbox.pendingCount == 1)
            localLoaded = true
        }
        #expect(inbox.claim(windowID: second, isReady: canProcess()) == request)
        #expect(inbox.claim(windowID: first, isReady: canProcess()) == nil)
        inbox.complete(requestID: request.id, windowID: second)
        #expect(inbox.pendingCount == 0)
    }

    @Test func personalTargetRequiresExplicitVerificationAndCurrentEvent() throws {
        let origin = try origin(), inbox = AppPushInbox()
        let request = try #require(inbox.enqueuePersonalReminder(origin))
        let context = MovieRatingWriteContext(groupId: origin.payload.groupID, activationID: UUID())
        let unverified = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [origin.payload.eventID])
        #expect(unverified.destination == nil && unverified.rating == nil && unverified.feedback != nil)
        let verified = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [origin.payload.eventID], personalReminderVerified: true)
        #expect(verified.destination == .movieNight(origin.payload.eventID))
        #expect(verified.rating == nil && verified.feedback == nil)
        let removed = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [], personalReminderVerified: true)
        #expect(removed.destination == nil && removed.feedback != nil)
        let wrongGroup = MovieRatingWriteContext(groupId: "another-group", activationID: UUID())
        #expect(AppPushTargetResolver.resolve(request, context: wrongGroup,
            watchedIDs: [], backlogIDs: [], eventIDs: [origin.payload.eventID],
            personalReminderVerified: true).destination == nil)
    }

    @Test func malformedPersonalRequestNeverFallsBackToActivityEvenWhenMarkedVerified() throws {
        let origin = try origin()
        let context = MovieRatingWriteContext(groupId: origin.payload.groupID, activationID: UUID())
        let variants: [AppPushInbox.Request] = [
            .init(id: UUID(), groupID: origin.payload.groupID, kind: "personalMovieNightReminder.v2",
                movieID: nil, eventID: origin.payload.eventID, reviewerID: nil, personalReminder: origin),
            .init(id: UUID(), groupID: origin.payload.groupID, kind: "personalMovieNightReminder",
                movieID: nil, eventID: origin.payload.eventID, reviewerID: origin.payload.recipientID,
                personalReminder: origin),
            .init(id: UUID(), groupID: "wrong-original-group", kind: "personalMovieNightReminder",
                movieID: nil, eventID: origin.payload.eventID, reviewerID: nil, personalReminder: origin),
            .init(id: UUID(), groupID: origin.payload.groupID, kind: "personalMovieNightReminder",
                movieID: nil, eventID: UUID(), reviewerID: nil, personalReminder: origin),
            .init(id: UUID(), groupID: origin.payload.groupID, kind: "personalMovieNightReminder",
                movieID: nil, eventID: origin.payload.eventID, reviewerID: nil)
        ]
        for request in variants {
            let result = AppPushTargetResolver.resolve(request, context: context,
                watchedIDs: [], backlogIDs: [], eventIDs: [origin.payload.eventID], personalReminderVerified: true)
            #expect(result.destination == nil && result.rating == nil && result.feedback != nil)
        }
    }

    private func origin() throws -> MovieNightReminderOpeningContext {
        let event = MovieNightReminderPlannerTestSupport.event()
        let payload = MovieNightReminderPayload(groupID: event.groupId, eventID: event.id,
            recipientID: MovieNightReminderPlannerTestSupport.member, choiceID: UUID(),
            scheduleGeneration: 1, term: try event.termIdentity())
        return try #require(MovieNightReminderOpeningContext(requestID: payload.requestID, payload: payload))
    }
}
