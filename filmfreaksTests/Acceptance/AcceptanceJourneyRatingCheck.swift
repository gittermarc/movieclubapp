import Foundation
import Testing
@testable import filmfreaks

@MainActor
enum AcceptanceJourneyRatingCheck {
    static func saveAndContinue(_ f: AcceptanceJourneyFixture, event: MovieNightEvent) async throws {
        try await saveAndContinue(f, event: event, movieID: f.backlog.id, restoredComment: nil)
    }

    static func saveAndContinue(_ f: AcceptanceJourneyFixture, event: MovieNightEvent,
                                movieID: UUID, restoredComment: String?) async throws {
        let route = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        #expect(route.isCurrent && route.request.movieId == movieID)
        let drafts = RatingDraftStore(rootURL: f.resources.rootURL, timing: f.discovery?.ratingClock, debounce: 600)
        let handoff = AppRatingHandoffCoordinator()
        let continuation = MovieRatingContinuationModel()
        continuation.bind(movieStore: f.movies, userStore: f.users, handoff: handoff,
            contextProvider: { ClubHomeModel.liveContext(movieStore: f.movies, userStore: f.users) })
        defer { continuation.stop(); handoff.cancelPending() }
        let session = MovieRatingFlowSession(request: route.request, draftStore: drafts)
        await session.activate(movieStore: f.movies, userStore: f.users)
        #expect(session.editor.context?.key.movieId == movieID)
        #expect(session.editor.context?.key.reviewerId == f.member.id)
        if let restoredComment {
            #expect(session.editor.content.comment == restoredComment)
            #expect(session.editor.hasDraft && session.editor.canSubmit)
        } else {
            session.editor.editComment("Ein vollständiger Textbeitrag")
        }
        let dismissals = TestEventCounter()
        let registered = handoff.register(id: session.request.id,
            close: { await session.checkpointForNavigation() }, dismiss: { dismissals.increment() })
        #expect(registered)
        var next: MovieRatingFlowRequest?
        await continuation.saveAndContinue(session: session, openNext: { id in
            next = continuation.takeNextRequest(runID: id)
        })
        try await dataSafetyEventually("The actual rating save must request its existing host dismissal") {
            dismissals.value == 1
        }
        #expect(next == nil)
        #expect(handoff.activeSessionID == session.request.id)
        session.didDisappear()
        continuation.hostDidDisappear(session.request)
        #expect(next == nil)
        // Only the real host's onDismiss acknowledgement authorizes the next editor.
        handoff.didDismiss(id: session.request.id)
        let request = try #require(next)
        #expect(request.movieId == f.watched.id)
        #expect(request.writeContext == f.movies.ratingWriteContext)
        let nextSession = MovieRatingFlowSession(request: request, draftStore: drafts,
            continuationAdmission: { continuation.admits(request) })
        await nextSession.activate(movieStore: f.movies, userStore: f.users)
        continuation.hostDidAppear(request)
        #expect(nextSession.editor.context?.key.movieId == f.watched.id)
        let saved = try #require(f.persistence.loadMoviesStrict(groupId: f.group).first { $0.id == movieID })
        #expect(saved.ratings.count == 1)
        #expect(saved.ratings[0].reviewerId == f.member.id)
        #expect(saved.ratings[0].scores.values.allSatisfy { $0 == 0 })
        #expect(saved.ratings[0].averageStars == nil && saved.ratings[0].fazitScore == nil)
        #expect(!f.homeSnapshot().missingRatingMovieIDs.contains(movieID))
        #expect(f.homeSnapshot().missingRatingMovieIDs.contains(f.watched.id))
        let originalKey = try #require(session.editor.context?.key)
        let reader = RatingDraftStore(rootURL: f.resources.rootURL, timing: f.discovery?.ratingClock)
        let reloadedDraft = try await reader.load(key: originalKey)
        #expect(reloadedDraft == nil)
    }
}
