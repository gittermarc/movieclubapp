import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieMetadataPopularityProvenanceTests {
    @Test func repeatedDetailCacheReadsKeepTheirOriginalObservation() async throws {
        let resources = DataSafetyResources(component: "person-credits-cache-provenance")
        defer { try? resources.dispose() }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let original = Date(timeIntervalSince1970: 10_000)
        let reopening = original.addingTimeInterval(31 * 24 * 60 * 60)
        await cache.write(MovieMetadataTestFixtures.makeDetails(),
                          for: .movieDetails(movieID: 42), policy: .movieDetails,
                          now: original)
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { _ in
                Issue.record("A cache-only provenance read reached the network")
                throw CancellationError()
            },
            fetchMovieWatchProviders: { _, _ in nil },
            now: { reopening }
        ), cacheStore: cache)
        let firstRead = await repository.cachedMetadata(for: 42, profile: .detailPage(regionCode: "DE"))
        let secondRead = await repository.cachedMetadata(for: 42, profile: .detailPage(regionCode: "DE"))
        let first = try #require(firstRead)
        let second = try #require(secondRead)
        #expect(first.freshness == .stale)
        #expect(first.detailsObservedAt == original)
        #expect(second.detailsObservedAt == original)

        let people = PersonPopularityStore(defaults: resources.defaults, now: { reopening }, fetch: { _ in
            Issue.record("Credits ingestion requested a person transport")
            throw CancellationError()
        })
        let newer = original.addingTimeInterval(24 * 60 * 60)
        people.seed(personId: 100, popularity: 90, observedAt: newer)
        var ingested: [Date?] = []
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository,
            ingestPopularityFromCredits: { credits, observedAt in
                ingested.append(observedAt)
                people.ingestPopularity(fromCredits: credits.cast, crew: credits.crew, observedAt: observedAt)
            }
        ))
        coordinator.applyRepositoryResult(first, movieId: 42, effectiveRegionCode: "DE")
        coordinator.applyRepositoryResult(second, movieId: 42, effectiveRegionCode: "DE")
        #expect(ingested.count == 2)
        #expect(ingested.allSatisfy { $0 == original })
        #expect(people.records[100]?.observedAt == newer)
        #expect(people.popularitySnapshot()[100] == 90)
        #expect(!people.isFreshSuccess(for: 100))
        #expect(people.records[101]?.observedAt == original)
        #expect(people.popularitySnapshot()[101] == 11)
        #expect(!people.isFreshSuccess(for: 101))
    }

    @Test func unknownResultForwardsNoInventedObservation() {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { _ in throw CancellationError() },
            fetchMovieWatchProviders: { _, _ in nil }
        ))
        var ingested: [Date?] = []
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository,
            ingestPopularityFromCredits: { _, observedAt in ingested.append(observedAt) }
        ))
        coordinator.applyRepositoryResult(.init(
            response: .init(details: MovieMetadataTestFixtures.makeDetails(), watchProvidersCountry: nil),
            freshness: .fresh
        ), movieId: 42, effectiveRegionCode: "DE")
        #expect(ingested.count == 1)
        #expect(ingested.first == .some(nil))
    }

    @Test func networkObservationPersistsAsTheSameCacheTime() async throws {
        let resources = DataSafetyResources(component: "person-credits-network-provenance")
        defer { try? resources.dispose() }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let observedAt = Date(timeIntervalSince1970: 50_000)
        let probe = MovieMetadataRepositoryProbe()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                await probe.recordDetails()
                return MovieMetadataTestFixtures.makeDetails(id: id)
            },
            fetchMovieWatchProviders: { _, _ in nil },
            now: { observedAt }
        ), cacheStore: cache)
        let firstResult = try await repository.refreshMetadata(for: 42, profile: .quickAdd)
        let secondResult = try await repository.metadataResult(for: 42, profile: .quickAdd)
        let cachedRead = await repository.cachedMetadata(for: 42, profile: .quickAdd)
        let cached = try #require(cachedRead)
        let calls = await probe.detailsCount()
        #expect(calls == 1)
        #expect(firstResult.detailsObservedAt == observedAt)
        #expect(secondResult.detailsObservedAt == observedAt)
        #expect(cached.detailsObservedAt == observedAt)
        #expect(cached.response.details.credits?.cast.map(\.id) == [100, 101])

        let people = PersonPopularityStore(defaults: resources.defaults, now: { observedAt }, fetch: { _ in
            Issue.record("New credits should be sufficient without a person request")
            throw CancellationError()
        })
        people.seed(personId: 100, popularity: 90, observedAt: observedAt.addingTimeInterval(-86_400))
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { credits, time in
                people.ingestPopularity(fromCredits: credits.cast, crew: credits.crew, observedAt: time)
            }
        ))
        coordinator.applyRepositoryResult(firstResult, movieId: 42, effectiveRegionCode: "DE")
        #expect(people.records[100]?.observedAt == observedAt)
        #expect(people.popularitySnapshot()[100] == 12)
        #expect(people.isFreshSuccess(for: 100))
    }
}
