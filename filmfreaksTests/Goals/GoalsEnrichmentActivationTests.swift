import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GoalsEnrichmentActivationTests {
    @Test(arguments: [false, true])
    func delayedEnrichmentCannotChangeOtherActivation(returnToOriginalGroup: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        var original = fixture.movie
        original.tmdbId = 42
        movies.movies = [original]
        let context = movies.ratingWriteContext
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let update = GoalsMetadataEnrichment.Update(
            sourceMovie: original, patch: MovieMetadataLoadedMoviePatch(details: MovieMetadataTestFixtures.makeDetails())
        )
        let task = Task {
            await gate.wait()
            GoalsMetadataEnrichment.apply([update], types: [.genre, .keyword, .director], context: context, movieStore: movies)
        }
        try await waitForBuild(gate, task: task)
        movies.currentGroupId = "b"
        if returnToOriginalGroup { movies.currentGroupId = "a" }
        // Even identical film IDs and unchanged arrays do not make the old activation valid.
        let before = movies.movies
        gate.release()
        await task.value
        #expect(movies.movies == before)
        #expect(movies.movies.first?.genres == nil)
        #expect(movies.ratingWriteContext != context)
    }

    @Test func delayedEnrichmentPreservesNewerFieldsAndRatings() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        var original = fixture.movie
        original.tmdbId = 42
        movies.movies = [original]
        let context = movies.ratingWriteContext
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let update = GoalsMetadataEnrichment.Update(
            sourceMovie: original, patch: MovieMetadataLoadedMoviePatch(details: MovieMetadataTestFixtures.makeDetails())
        )
        let task = Task {
            await gate.wait()
            GoalsMetadataEnrichment.apply([update], types: [.genre, .keyword, .director], context: context, movieStore: movies)
        }
        try await waitForBuild(gate, task: task)
        var latest = original
        latest.genres = ["Locally corrected"]
        latest.genreIds = [999]
        latest.ratings = [fixture.rating("Written while loading")]
        latest.watchedLocation = "Cinema"
        movies.movies = [latest]
        gate.release()
        await task.value
        let result = try #require(movies.movies.first)
        #expect(result.genres == ["Locally corrected"])
        #expect(result.genreIds == [999])
        #expect(result.ratings == latest.ratings)
        #expect(result.watchedLocation == "Cinema")
        #expect(result.keywordIds == [10, 11])
        #expect(result.directors?.first?.personId == 200)
    }

    @Test(arguments: [false, true])
    func delayedEnrichmentRejectsRemovedOrRemappedMovie(removed: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        var original = fixture.movie
        original.tmdbId = 42
        movies.movies = [original]
        let context = movies.ratingWriteContext
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let update = GoalsMetadataEnrichment.Update(
            sourceMovie: original, patch: MovieMetadataLoadedMoviePatch(details: MovieMetadataTestFixtures.makeDetails())
        )
        let task = Task {
            await gate.wait()
            GoalsMetadataEnrichment.apply([update], types: [.genre], context: context, movieStore: movies)
        }
        try await waitForBuild(gate, task: task)
        if removed {
            movies.movies = []
        } else {
            var remapped = original
            remapped.tmdbId = 99
            movies.movies = [remapped]
        }
        let before = movies.movies
        gate.release()
        await task.value
        #expect(movies.movies == before)
    }

    private func waitForBuild(_ gate: SnapshotBuildTestGate, task: Task<Void, Never>) async throws {
        do {
            try await waitForGoals { gate.isHolding }
        } catch {
            // Drain a late-registering task before its isolated files are removed.
            gate.release()
            await task.value
            throw error
        }
    }
}
