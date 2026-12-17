import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PushDeepLinkTargetTests {
    @Test func payloadKeepsOnlyActuallySuppliedValidUUIDs() throws {
        let movie = UUID(), event = UUID(), reviewer = UUID()
        let link = try #require(PushDeepLinkRouter.parse(userInfo: [
            "groupId": "  group-a\n", "kind": " rating ", "movieId": " \(movie.uuidString) ",
            "eventId": event.uuidString, "reviewerId": reviewer.uuidString
        ]))
        #expect(link.groupId == "group-a")
        #expect(link.kind == "rating")
        #expect(link.movieID == movie)
        #expect(link.eventID == event)
        #expect(link.reviewerID == reviewer)
    }

    @Test(arguments: ["movie", "rating", "movieNightActivity"])
    func absentOrMalformedIDsNeverInventTargets(kind: String) throws {
        let missing = try #require(PushDeepLinkRouter.parse(userInfo: ["groupId": "a", "kind": kind]))
        #expect(missing.movieID == nil && missing.eventID == nil && missing.reviewerID == nil)
        let invalid = try #require(PushDeepLinkRouter.parse(userInfo: [
            "groupId": "a", "kind": kind, "movieId": "not-a-uuid", "eventId": 42, "reviewerId": ""
        ]))
        #expect(invalid.movieID == nil && invalid.eventID == nil && invalid.reviewerID == nil)
        #expect(PushDeepLinkRouter.parse(userInfo: ["groupId": " \n ", "kind": kind]) == nil)
    }

    @Test func realRouterQueuesTypedIDsOnceAndNotificationDoesNotReenqueue() throws {
        let inbox = AppPushInbox(), window = UUID(), movie = UUID(), reviewer = UUID()
        PushDeepLinkRouter.route(userInfo: ["groupId": "a", "kind": "rating",
            "movieId": movie.uuidString, "reviewerId": reviewer.uuidString], inbox: inbox)
        #expect(inbox.pendingCount == 1)
        let request = try #require(inbox.claim(windowID: window, isReady: true))
        #expect(request.movieID == movie && request.reviewerID == reviewer)
        inbox.complete(requestID: request.id, windowID: window)
        #expect(inbox.claim(windowID: window, isReady: true) == nil)
    }

    @Test func movieAndRatingTargetsUseCurrentCollectionAndPreserveReviewerAsReadContext() throws {
        let movie = UUID(), reviewer = UUID(), context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let inbox = AppPushInbox()
        let request = try #require(inbox.enqueue(groupID: "a", kind: "rating", movieID: movie, reviewerID: reviewer))
        let watched = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [movie], backlogIDs: [], eventIDs: [])
        #expect(watched.destination == .movie(movie))
        #expect(watched.rating?.entry == .allRatings)
        #expect(watched.rating?.movieId == movie)
        #expect(watched.rating?.writeContext == context)
        #expect(request.reviewerID == reviewer)
        let backlog = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [movie], eventIDs: [])
        #expect(backlog.destination == .movie(movie))
        #expect(backlog.rating == nil)
        let removed = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [])
        #expect(removed.destination == .activity)
        #expect(removed.feedback != nil)
    }

    @Test func missingIDsAndRemovedEventsUseTheCompleteActivityFeed() throws {
        let inbox = AppPushInbox(), event = UUID()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let eventRequest = try #require(inbox.enqueue(groupID: "a", kind: "movieNightActivity", eventID: event))
        #expect(AppPushTargetResolver.resolve(eventRequest, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [event]).destination == .movieNight(event))
        let removed = AppPushTargetResolver.resolve(eventRequest, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [])
        #expect(removed.destination == .activity && removed.feedback != nil)
        for kind in ["rating", "movie", "movieNightActivity", "unknown"] {
            let request = try #require(inbox.enqueue(groupID: "a", kind: kind))
            let result = AppPushTargetResolver.resolve(request, context: context,
                watchedIDs: [], backlogIDs: [], eventIDs: [])
            #expect(result.destination == .activity && result.rating == nil)
        }
    }

    @Test func removedTargetOpensActivityBeforePresentingItsNoticeOnce() throws {
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let state = AppShellState()
        state.activate(context: context)
        state.selectedTab = .movies
        let inbox = AppPushInbox()
        let request = try #require(inbox.enqueue(groupID: "a", kind: "movie", movieID: UUID()))
        let removed = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [])
        state.applyPushResolution(removed, requestID: request.id, context: context)
        #expect(state.selectedTab == .club)
        #expect(state.clubPath == [.activity])
        #expect(state.feedbackMessage == nil)
        #expect(state.pendingActivityFeedback?.requestID == request.id)
        state.showActivityFeedback(requestID: request.id, current: context)
        #expect(state.feedbackMessage == "Der Film ist in dieser Gruppe nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe.")
        state.feedbackMessage = nil
        state.showActivityFeedback(requestID: request.id, current: context)
        #expect(state.feedbackMessage == nil)
        #expect(state.clubPath == [.activity])
    }

    @Test func activityNoticeCannotOutliveDeliveryDestinationOrActivation() throws {
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let state = AppShellState()
        state.activate(context: context)
        let inbox = AppPushInbox()
        let request = try #require(inbox.enqueue(groupID: "a", kind: "movieNightActivity", eventID: UUID()))
        let removed = AppPushTargetResolver.resolve(request, context: context,
            watchedIDs: [], backlogIDs: [], eventIDs: [])
        let newer = UUID()
        state.applyPushResolution(removed, requestID: request.id, context: context)
        state.applyPushResolution(removed, requestID: newer, context: context)
        state.showActivityFeedback(requestID: request.id, current: context)
        #expect(state.pendingActivityFeedback?.requestID == newer)
        #expect(state.feedbackMessage == nil)
        state.showActivityFeedback(requestID: newer, current: context)
        #expect(state.feedbackMessage == "Der Filmabend ist nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe.")

        state.applyPushResolution(removed, requestID: UUID(), context: context)
        state.clubPath.removeAll()
        #expect(state.pendingActivityFeedback?.requestID == nil)
        state.applyPushResolution(removed, requestID: UUID(), context: context)
        state.selectedTab = .stats
        #expect(state.pendingActivityFeedback?.requestID == nil)
        state.applyPushResolution(removed, requestID: request.id, context: context)
        let next = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: next)
        state.showActivityFeedback(requestID: request.id, current: next)
        #expect(state.pendingActivityFeedback?.requestID == nil)
        #expect(state.feedbackMessage == nil)
        #expect(state.clubPath.isEmpty)
    }
}
