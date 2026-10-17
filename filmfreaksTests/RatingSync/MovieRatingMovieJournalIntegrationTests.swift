import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingMovieJournalIntegrationTests {
    @Test func durableMovieDeleteWinsOverAnOldCacheAndAPendingOfflineRatingOnRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let first = fixture.makeStore()
        let result = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Bewertung noch ausstehend"))
        #expect(result == .savedPendingSync)
        first.movieDirtyJournal.recordDelete(movieID: fixture.movie.id, groupId: nil)
        let oldCache = try fixture.persistence.loadMoviesStrict(groupId: nil)
        let pendingRatings = try fixture.journal.entries(groupId: nil)
        #expect(oldCache.map(\.id) == [fixture.movie.id])
        #expect(pendingRatings.count == 1)
        first.ratingSyncCoordinator?.cancelScheduledFlush()

        let restarted = fixture.makeStore()

        #expect(restarted.movies.isEmpty)
        #expect(restarted.backlogMovies.isEmpty)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func staleMovieSaveJournalPreservesTheAlreadyAcknowledgedRatingCacheOnRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let first = fixture.makeStore()
        _ = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Bestätigter Ratingstand"))
        fixture.network.online = true
        try await fixture.flush(first)
        #expect(first.pendingRatingChangesCount == 0)
        var staleMovie = fixture.movie
        staleMovie.title = "Noch ausstehende Metadaten"
        staleMovie.ratings = [fixture.rating("Veralteter eingebetteter Ratingstand")]
        first.movieDirtyJournal.recordSave(movie: staleMovie, isBacklog: false, groupId: nil)
        let confirmedCache = try fixture.persistence.loadMoviesStrict(groupId: nil)
        #expect(confirmedCache.first?.ratings.first?.comment == "Bestätigter Ratingstand")
        fixture.network.online = false

        let restarted = fixture.makeStore()

        #expect(restarted.movies.first?.title == "Noch ausstehende Metadaten")
        #expect(fixture.comment(in: restarted) == "Bestätigter Ratingstand")
        #expect(restarted.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.count == 1)
    }
}
