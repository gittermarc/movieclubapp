import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension AcceptanceRecommendationJourneyTests {
    func rateAfterRelaunch(_ f: AcceptanceJourneyFixture, event: MovieNightEvent, id: UUID) async throws {
        let route = try #require(MovieNightRatingRoute(event: event,
            movies: f.movies, users: f.users, nights: f.nights))
        try #require(route.isCurrent && route.request.movieId == id)
        let drafts = RatingDraftStore(rootURL: f.resources.rootURL, timing: f.discovery?.ratingClock,
                                      debounce: 600)
        let editor = MovieRatingFlowSession(request: route.request, draftStore: drafts)
        await editor.activate(movieStore: f.movies, userStore: f.users)
        let latest = "Ein vollständiger Textbeitrag"
        editor.editor.editComment("Diese Fassung wird ersetzt")
        editor.editor.editComment(latest)
        let revision = try #require(editor.editor.draftRevision)
        let checkpoint = await editor.checkpointForNavigation()
        try #require(checkpoint)
        editor.didDisappear()
        let key = RatingDraftKey(groupId: f.group, movieId: id, reviewerId: f.member.id)
        let cold = RatingDraftStore(rootURL: f.resources.rootURL, timing: f.discovery?.ratingClock)
        let restored = try await cold.load(key: key)
        #expect(restored?.revision == revision && restored?.content.comment == latest)
        let other = RatingDraftKey(groupId: f.group, movieId: id, reviewerId: f.namesake.id)
        let unrelated = try await cold.load(key: other)
        #expect(unrelated == nil)
        await f.restart()
        let reloaded = try f.event(event.id)
        #expect(reloaded.completion == event.completion)
        #expect(f.movies.movies.first { $0.id == id }?.ratings.isEmpty == true)
        #expect(f.homeSnapshot().missingRatingMovieIDs.contains(id))
        try await AcceptanceJourneyRatingCheck.saveAndContinue(f, event: reloaded,
            movieID: id, restoredComment: latest)
    }

    func verifyFinalState(_ f: AcceptanceJourneyFixture, event: MovieNightEvent, id: UUID) async throws {
        await f.restart()
        let finished = try f.event(event.id)
        #expect(finished.completion == event.completion)
        let disk = try await f.local.loadConfirmed()
        #expect(disk.pollFinalizations.count == 2)
        #expect(disk.pollBallotsByGroup[f.group]?.count == 4)
        #expect(f.movies.backlogMovies.map(\.id) == [f.backlog.id])
        #expect(f.movies.movies.filter { $0.tmdbId == 202 }.map(\.id) == [id])
        let movie = try #require(f.movies.movies.first { $0.id == id })
        #expect(movie.ratings.count == 1)
        let saved = try #require(movie.ratings.first)
        #expect(saved.reviewerId == f.member.id)
        #expect(saved.comment == "Ein vollständiger Textbeitrag")
        #expect(saved.averageStars == nil && saved.fazitScore == nil)
        let history = try #require(f.movies.movies.first { $0.id == f.watched.id })
        #expect(history.watchedDate == nil && history.ratings.isEmpty)

        let window = try await AcceptanceJourneySearch(f)
        defer { window.model.suspend() }
        #expect(window.feedback.entries.isEmpty)
        #expect(window.source.plans.last == [202, 12, 11])
        #expect(window.cards.contains(301) && window.cards.contains(201))
        #expect(!window.cards.contains(202))
        let rejected = try window.replay()
        #expect(rejected == nil)
        #expect(f.movies.backlogMovies.map(\.id) == [f.backlog.id])
        #expect(window.source.details == [202, 202])
    }
}
