import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalGoalsMetadataEnrichmentTests {
    @Test func heldDetailsPreserveEveryUnrelatedMovieField() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "goals")
        defer { fixture.cleanup() }
        let gate = OptionalGoalsDetailsGate()
        defer { gate.releaseAll() }
        let store = makeStore(fixture, gate: gate)
        var source = fixture.movie
        source.tmdbId = 42
        store.movies = [source]
        let task = Task { await store.enrichGoalsMetadata(targets: [source], types: [.genre]) { true } }
        try await waitFor(gate, tasks: [task]) { gate.calls == [42] }

        var latest = source
        latest.title = "Edited title"
        latest.year = "2025"
        latest.tmdbRating = 3.5
        latest.posterPath = "/changed.jpg"
        latest.ratings = [fixture.rating("Saved during details")]
        latest.watchedDate = Date(timeIntervalSince1970: 1_700_000_000)
        latest.watchedLocation = "Cinema"
        latest.suggestedBy = "Lara"
        latest.addedAt = Date(timeIntervalSince1970: 1_600_000_000)
        latest.addedById = UUID()
        latest.addedByName = "Claudia"
        latest.cast = [CastMember(personId: 999, name: "Local cast")]
        latest.directors = [CastMember(personId: 998, name: "Local director")]
        latest.keywords = ["Local keyword"]
        latest.keywordIds = [997]
        latest.groupName = "Current group name"
        store.movies = [latest]
        gate.releaseAll()
        await task.value

        var expected = latest
        expected.genres = ["Science Fiction", "Drama"]
        expected.genreIds = [1, 2]
        #expect(store.movies == [expected])
    }

    @Test func overlappingTriggersShareTransportAndMergeOnlyRequestedTypes() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "goals")
        defer { fixture.cleanup() }
        let gate = OptionalGoalsDetailsGate()
        defer { gate.releaseAll() }
        let store = makeStore(fixture, gate: gate)
        var first = fixture.movie
        first.tmdbId = 42
        var second = Movie(title: "Second", year: "2026", tmdbId: 43)
        second.groupId = first.groupId
        store.movies = [first, second]
        let original = Task { await store.enrichGoalsMetadata(targets: [first], types: [.genre]) { true } }
        try await waitFor(gate, tasks: [original]) { gate.calls == [42] }
        let duplicate = Task { await store.enrichGoalsMetadata(targets: [first], types: [.genre]) { true } }
        let additions = Task { await store.enrichGoalsMetadata(targets: [second], types: [.keyword]) { true } }
        // Give both callers their actor turn before releasing the held source.
        await Task.yield()
        await Task.yield()
        gate.releaseAll()
        await original.value
        await duplicate.value
        await additions.value

        #expect(gate.calls.sorted() == [42, 43])
        let firstResult = try #require(store.movies.first { $0.id == first.id })
        let secondResult = try #require(store.movies.first { $0.id == second.id })
        #expect(firstResult.genreIds == [1, 2])
        #expect(firstResult.keywordIds == nil)
        #expect(firstResult.directors == nil)
        #expect(secondResult.keywordIds == [10, 11])
        #expect(secondResult.genreIds == nil)
        #expect(secondResult.directors == nil)
    }

    @Test(arguments: ["runtime", "remove-reinsert", "list-roundtrip", "tmdb-roundtrip"])
    func oldDetailsCannotRegainSourceRights(change: String) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "goals")
        defer { fixture.cleanup() }
        let gate = OptionalGoalsDetailsGate()
        defer { gate.releaseAll() }
        let store = makeStore(fixture, gate: gate)
        var source = fixture.movie
        source.tmdbId = 42
        store.movies = [source]
        let task = Task { await store.enrichGoalsMetadata(targets: [source], types: [.genre]) { true } }
        try await waitFor(gate, tasks: [task]) { gate.calls == [42] }
        switch change {
        case "runtime": store.invalidateCloudRefreshRuntime()
        case "remove-reinsert":
            store.movies = []
            store.movies = [source]
        case "list-roundtrip":
            store.movies = []
            store.backlogMovies = [source]
            store.backlogMovies = []
            store.movies = [source]
        default:
            var changed = source
            changed.tmdbId = 43
            store.movies = [changed]
            store.movies = [source]
        }
        let expected = store.movies
        gate.releaseAll()
        await task.value
        #expect(store.movies == expected)
    }

    @Test func oldCompletionCannotClearNewActivationOwner() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "goals")
        defer { fixture.cleanup() }
        let gate = OptionalGoalsDetailsGate()
        defer { gate.releaseAll() }
        let store = makeStore(fixture, gate: gate)
        var oldSource = fixture.movie
        oldSource.tmdbId = 42
        store.movies = [oldSource]
        let old = Task { await store.enrichGoalsMetadata(targets: [oldSource], types: [.genre]) { true } }
        try await waitFor(gate, tasks: [old]) { gate.calls == [42] }
        let newSource = Movie(title: "New activation", year: "2026", tmdbId: 43)
        try fixture.persistence.saveMoviesImmediately([newSource], groupId: "new-goals")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "new-goals")
        store.currentGroupId = "new-goals"
        let current = Task { await store.enrichGoalsMetadata(targets: [newSource], types: [.keyword]) { true } }
        try await waitFor(gate, tasks: [old, current]) { gate.calls.contains(43) }
        gate.release(42)
        await old.value
        let duplicate = Task { await store.enrichGoalsMetadata(targets: [newSource], types: [.keyword]) { true } }
        await Task.yield()
        gate.releaseAll()
        await current.value
        await duplicate.value
        #expect(gate.calls.filter { $0 == 43 }.count == 1)
        #expect(store.movies.first?.keywordIds == [10, 11])
        #expect(store.movies.first?.genreIds == nil)
    }

    @Test func matchingSecondConsumerSurvivesFirstConsumerInvalidation() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "goals")
        defer { fixture.cleanup() }
        let gate = OptionalGoalsDetailsGate()
        defer { gate.releaseAll() }
        let store = makeStore(fixture, gate: gate)
        var source = fixture.movie
        source.tmdbId = 42
        store.movies = [source]
        let firstConsumer = OptionalGoalsConsumerState()
        let secondConsumer = OptionalGoalsConsumerState()
        let first = Task {
            await store.enrichGoalsMetadata(targets: [source], types: [.genre]) { firstConsumer.valid }
        }
        try await waitFor(gate, tasks: [first]) { gate.calls == [42] }
        let second = Task {
            await store.enrichGoalsMetadata(targets: [source], types: [.genre]) {
                secondConsumer.checked = true
                return secondConsumer.valid
            }
        }
        try await waitFor(gate, tasks: [first, second]) { secondConsumer.checked }
        firstConsumer.valid = false
        gate.releaseAll()
        await first.value
        await second.value
        #expect(gate.calls == [42])
        #expect(store.movies.first?.genreIds == [1, 2])
    }

    private func makeStore(_ fixture: MovieRatingIntegrationFixture, gate: OptionalGoalsDetailsGate) -> MovieStore {
        let service = OptionalMovieMetadataService(transport: .init(
            credits: { _ in TMDbCredits(cast: [], crew: []) },
            details: { id in await gate.fetch(id) }
        ))
        return MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: fixture.persistence, defaults: fixture.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            optionalMetadataService: service, automaticallyEnrichMovieMetadata: false,
            optionalMetadataSeedSink: { _, _ in }
        ))
    }

    private func waitFor(_ gate: OptionalGoalsDetailsGate, tasks: [Task<Void, Never>],
                         predicate: () -> Bool) async throws {
        do {
            try await waitForGoals(predicate)
        } catch {
            gate.releaseAll()
            for task in tasks { await task.value }
            throw error
        }
    }
}

@MainActor
private final class OptionalGoalsDetailsGate {
    private(set) var calls: [Int] = []
    private var continuations: [Int: CheckedContinuation<TMDbMovieDetails, Never>] = [:]
    private var released = false

    func fetch(_ id: Int) async -> TMDbMovieDetails {
        calls.append(id)
        if released { return MovieMetadataTestFixtures.makeDetails(id: id) }
        return await withCheckedContinuation { continuations[id] = $0 }
    }

    func release(_ id: Int) {
        continuations.removeValue(forKey: id)?.resume(returning: MovieMetadataTestFixtures.makeDetails(id: id))
    }

    func releaseAll() {
        released = true
        for id in Array(continuations.keys) { release(id) }
    }
}

@MainActor
private final class OptionalGoalsConsumerState {
    var valid = true
    var checked = false
}
