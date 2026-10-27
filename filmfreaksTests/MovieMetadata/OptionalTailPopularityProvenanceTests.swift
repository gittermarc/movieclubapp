import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailPopularityProvenanceTests {
    @Test func castAndGoalFollowUpsForwardTheirOriginalTransportTimes() async throws {
        let resources = DataSafetyResources(component: "optional-tail-person-provenance")
        defer { try? resources.dispose() }
        var instant = Date(timeIntervalSince1970: 10_000)
        let people = PersonPopularityStore(defaults: resources.defaults, now: { instant }, fetch: { _ in
            Issue.record("Optional movie credits unexpectedly requested a person")
            throw CancellationError()
        })
        let film = Movie(title: "Legacy", year: "2026", tmdbId: 42,
                         cast: [CastMember(personId: -1, name: "Legacy name")])
        try resources.persistence.saveMoviesImmediately([film], groupId: nil)
        try resources.persistence.saveBacklogMoviesImmediately([], groupId: nil)
        var creditsCalls = 0
        var detailsCalls = 0
        let service = OptionalMovieMetadataService(transport: .init(
            credits: { _ in
                creditsCalls += 1
                return TMDbCredits(cast: [TMDbCast(id: 100, name: "Actor", popularity: 20,
                                                   character: nil, profile_path: nil)], crew: [])
            },
            details: { id in
                detailsCalls += 1
                return MovieMetadataTestFixtures.makeDetails(id: id)
            }
        ), now: { instant })
        var receivedTimes: [Date] = []
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, optionalMetadataService: service,
            automaticallyEnrichMovieMetadata: false, optionalMetadataSeedSink: { seeds, observedAt in
                receivedTimes.append(observedAt)
                people.ingestPopularity(seeds: seeds, observedAt: observedAt)
            }
        ))
        defer { store.invalidateOptionalMovieMetadata() }
        await store.migrateCastDataIfNeeded()
        #expect(creditsCalls == 1)
        #expect(receivedTimes == [instant])
        #expect(people.popularitySnapshot()[100] == 20)
        #expect(people.records[100]?.observedAt == instant)

        instant.addTimeInterval(60)
        let goalTime = instant
        await store.enrichGoalsMetadata(targets: store.movies, types: [.genre], isCurrent: { true })
        #expect(detailsCalls == 1)
        #expect(receivedTimes == [goalTime.addingTimeInterval(-60), goalTime])
        #expect(people.popularitySnapshot()[100] == 12)
        #expect(people.records[100]?.observedAt == goalTime)
        #expect(store.movies.first?.genreIds == [1, 2])

        // Reusing a completed optional observation is a cache read, not a new
        // person observation. It must keep the earlier timestamp.
        instant.addTimeInterval(60)
        await store.enrichGoalsMetadata(targets: store.movies, types: [.keyword], isCurrent: { true })
        #expect(detailsCalls == 1)
        #expect(receivedTimes.last == goalTime)
        #expect(people.records[100]?.observedAt == goalTime)
        #expect(store.movies.first?.keywordIds == [10, 11])
    }
}
