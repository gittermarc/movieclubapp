import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalCastBatchTests {
    private func film(_ name: String, _ id: Int) -> Movie {
        Movie(title: name, year: "2026", tmdbId: id, cast: [CastMember(personId: -1, name: name)])
    }

    @Test func positionsKeepFirstMatchAndRejectBothSidesOfATransfer() {
        let a = film("A", 41)
        let b = film("B", 42)
        let c = film("C", 43)
        let positions = OptionalMovieMetadataPositions(watched: [a, b, a], backlog: [b, c, c])
        #expect(positions.index(for: a.id, isBacklog: false) == 0)
        #expect(positions.index(for: c.id, isBacklog: true) == 1)
        #expect(positions.index(for: a.id, isBacklog: true) == nil)
        #expect(positions.index(for: b.id, isBacklog: false) == nil)
        #expect(positions.index(for: b.id, isBacklog: true) == nil)
    }

    @Test func mixedCreditsResolveCurrentPositionsAndSeedOnlySurvivingSources() async throws {
        let resources = DataSafetyResources(component: "optional-cast-batch")
        defer { try? resources.dispose() }
        let probe = OptionalTailCreditsProbe()
        let service = OptionalMovieMetadataService(transport: .init(
            credits: { try await probe.fetch($0) },
            details: { _ in throw CancellationError() }
        ), now: { probe.instant })
        let watched = film("Watched", 41)
        let backlog = film("Backlog", 41)
        let duringTransfer = film("In both lists", 41)
        let staleCast = film("Cast round trip", 41)
        let staleSource = film("Source round trip", 41)
        let empty = film("Crew only", 42)
        let failed = film("Offline", 43)
        try resources.persistence.saveMoviesImmediately([watched, staleCast, staleSource], groupId: nil)
        try resources.persistence.saveBacklogMoviesImmediately([backlog, duringTransfer, empty, failed], groupId: nil)
        var seeded: [Int] = []
        var times: [Date] = []
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, optionalMetadataService: service,
            automaticallyEnrichMovieMetadata: false, optionalMetadataSeedSink: { people, instant in
                seeded.append(contentsOf: people.map(\.personId))
                times.append(instant)
            }
        ))
        defer {
            store.invalidateOptionalMovieMetadata()
            probe.releaseAll()
        }
        let task = Task { await store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Mixed credits did not reach the local transport") {
            probe.requests.count == 3
        }
        #expect(probe.requests.sorted() == [41, 42, 43])

        var changedCast = staleCast
        changedCast.cast = [CastMember(personId: 888, name: "Replacement")]
        var changedSource = staleSource
        changedSource.tmdbId = 99
        store.movies = [watched, changedCast, changedSource]
        var corrected = watched
        corrected.title = "Corrected while waiting"
        store.movies = [staleCast, duringTransfer, corrected, staleSource]
        store.backlogMovies = [empty, failed, duringTransfer, backlog]

        probe.instant.addTimeInterval(60)
        let crew = TMDbCrew(id: 200, name: "Director", popularity: 12, job: "Director")
        for (index, id) in probe.requests.enumerated() {
            switch id {
            case 41: probe.finish(index + 1)
            case 42: probe.finish(index + 1, credits: TMDbCredits(cast: [], crew: [crew]))
            default: probe.finish(index + 1, error: URLError(.notConnectedToInternet))
            }
        }
        await task.value

        corrected.cast = [CastMember(personId: 100, name: "Current actor")]
        var updated = backlog
        updated.cast = corrected.cast
        let expectedWatched = [staleCast, duringTransfer, corrected, staleSource]
        let expectedBacklog = [empty, failed, duringTransfer, updated]
        #expect(store.movies == expectedWatched)
        #expect(store.backlogMovies == expectedBacklog)
        #expect(seeded.sorted() == [100, 100, 200])
        #expect(times == Array(repeating: probe.instant, count: 3))
        resources.persistence.flushPendingWritesForTesting()
        let fresh = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults)
        let savedWatched = try fresh.loadMoviesStrict(groupId: nil)
        let savedBacklog = try fresh.loadBacklogMoviesStrict(groupId: nil)
        #expect(savedWatched == expectedWatched)
        #expect(savedBacklog == expectedBacklog)
    }
}
