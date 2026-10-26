import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MoviePlanningMetadataCacheTests {
    @Test func freshFullDetailsAreReusedAndNarrowFactsHaveASeparateVerifiedKey() async throws {
        let resources = DataSafetyResources(component: "planning-facts-cache")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let probe = MovieMetadataRepositoryProbe()
        await store.write(MovieMetadataTestFixtures.makeDetails(id: 42), for: .movieDetails(movieID: 42),
                          policy: .movieDetails, now: now)
        let before = try bytes(resources, key: .movieDetails(movieID: 42))
        let cached = try await repository.planningFacts(for: 42, now: now) { id in
            await probe.recordDetails()
            return .init(movieID: id, genreIDs: [18], runtimeMinutes: 90)
        }
        #expect(cached.status == .fresh)
        #expect(cached.runtimeMinutes == 116)
        let initialCalls = await probe.detailsCount()
        #expect(initialCalls == 0)

        let refreshed = try await repository.planningFacts(for: 42, now: now.addingTimeInterval(31 * 86400)) { id in
            await probe.recordDetails()
            return .init(movieID: id, genreIDs: [18], runtimeMinutes: 90)
        }
        #expect(refreshed.status == .fresh)
        #expect(refreshed.runtimeMinutes == 90)
        let refreshCalls = await probe.detailsCount()
        #expect(refreshCalls == 1)
        #expect(try bytes(resources, key: .movieDetails(movieID: 42)) == before)
        let narrow = try await store.readRetainingBytes(MoviePlanningFacts.self,
            for: .planningFacts(movieID: 42), now: now.addingTimeInterval(31 * 86400))
        #expect(narrow?.payload?.schemaVersion == 1)
        #expect(narrow?.payload?.runtimeMinutes == 90)
        let selection = await repository.cachedPlanningFacts(for: 42, now: now.addingTimeInterval(31 * 86400))
        #expect(selection.runtimeMinutes == 90)
    }

    @Test func incompleteFullDetailsDoNotPreventFactsFetchAndSuccessfulUnknownDoesNotLoop() async throws {
        let resources = DataSafetyResources(component: "planning-facts-incomplete")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let probe = MovieMetadataRepositoryProbe()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let encoded = try JSONEncoder().encode(MovieMetadataTestFixtures.makeDetails())
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["runtime"] = NSNull()
        let incomplete = try JSONDecoder().decode(TMDbMovieDetails.self,
            from: JSONSerialization.data(withJSONObject: object))
        await store.write(incomplete, for: .movieDetails(movieID: 42), policy: .movieDetails, now: now)
        for _ in 0..<2 {
            let result = try await repository.planningFacts(for: 42, now: now) { id in
                await probe.recordDetails()
                return .init(movieID: id, genreIDs: [18], runtimeMinutes: 0)
            }
            #expect(result.runtimeMinutes == nil)
            #expect(result.status == .fresh)
        }
        let calls = await probe.detailsCount()
        #expect(calls == 1)
    }

    @Test func futureNarrowPayloadRemainsByteExactWithoutNetwork() async throws {
        let resources = DataSafetyResources(component: "planning-facts-future")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        await store.write(["schemaVersion": 99, "movieID": 42], for: .planningFacts(movieID: 42),
                          policy: .movieDetails, now: now)
        let before = try bytes(resources, key: .planningFacts(movieID: 42))
        let probe = MovieMetadataRepositoryProbe()
        do {
            _ = try await repository.planningFacts(for: 42, now: now) { id in
                await probe.recordDetails()
                return .init(movieID: id, genreIDs: [18], runtimeMinutes: 90)
            }
            Issue.record("Future planning facts were overwritten")
        } catch MoviePlanningCacheError.unsupportedVersion { }
        let calls = await probe.detailsCount()
        #expect(calls == 0)
        #expect(try bytes(resources, key: .planningFacts(movieID: 42)) == before)
    }

    @Test func freshPartialDetailRefreshRetainsUsableNarrowDimensions() async throws {
        let resources = DataSafetyResources(component: "planning-facts-partial-cache")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        try await store.writeVerified(MoviePlanningFacts(movieID: 42, genreIDs: [18], runtimeMinutes: 105),
            for: .planningFacts(movieID: 42), policy: .movieDetails, now: now)
        let encoded = try JSONEncoder().encode(MovieMetadataTestFixtures.makeDetails())
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["runtime"] = NSNull()
        let partial = try JSONDecoder().decode(TMDbMovieDetails.self,
            from: JSONSerialization.data(withJSONObject: object))
        await store.write(partial, for: .movieDetails(movieID: 42), policy: .movieDetails, now: now.addingTimeInterval(60))
        let cached = await repository.cachedPlanningFacts(for: 42, now: now.addingTimeInterval(120))
        #expect(cached.runtimeMinutes == 105)
        #expect(cached.genreIDs == [18])
        #expect(cached.cachedAt == now)
        let reused = try await repository.planningFacts(for: 42, now: now.addingTimeInterval(120)) { _ in
            throw TMDbError.requestFailed
        }
        #expect(reused == cached)
    }

    @Test func legacyNegativeIsUnknownUntilAnActualSuccessfulEmptyResponse() async throws {
        let resources = DataSafetyResources(component: "planning-provider-origin")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let key = TMDbMetadataCacheKey.watchProviders(movieID: 42, regionCode: "DE")
        await store.write(Optional<TMDbWatchProvidersCountry>.none, for: key,
                          policy: .negativeWatchProviders, now: now, isNegative: true)
        let legacy = await repository.cachedPlanningProviders(for: 42, regionCode: "de", now: now)
        #expect(legacy.outcome == .unknown)
        #expect(!legacy.isConfirmedFresh)
        let confirmed = try await repository.planningProviders(for: 42, regionCode: "DE", now: now) { _, _ in nil }
        #expect(confirmed.outcome == .noOffers)
        #expect(confirmed.isConfirmedFresh)
        let saved = try await store.readRetainingBytes(TMDbWatchProvidersCountry.self, for: key, now: now)
        #expect(saved?.entry.providerResult == "successful-response-v1")
        let reused = try await repository.planningProviders(for: 42, regionCode: "DE", now: now) { _, _ in
            throw TMDbError.requestFailed
        }
        #expect(reused.outcome == .noOffers)
        #expect(reused.isConfirmedFresh)
    }

    @Test func failedOrdinaryProviderRefreshDoesNotPoisonPositiveOrCreateNegativeCache() async throws {
        let resources = DataSafetyResources(component: "planning-provider-errors")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let now = Date()
        let key = TMDbMetadataCacheKey.watchProviders(movieID: 42, regionCode: "DE")
        await store.write(MovieMetadataTestFixtures.makeProviders(), for: key,
                          policy: .watchProviders, now: now)
        let before = try bytes(resources, key: key)
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { MovieMetadataTestFixtures.makeDetails(id: $0) },
            fetchMovieWatchProviders: { _, _ in throw TMDbError.decodingFailed }), cacheStore: store)
        for id in [42, 43] {
            do {
                _ = try await repository.refreshWatchProviders(for: id, regionCode: "DE")
                Issue.record("A failed provider request was reported as success")
            } catch TMDbError.decodingFailed { }
        }
        #expect(try bytes(resources, key: key) == before)
        let absent = try await store.readRetainingBytes(TMDbWatchProvidersCountry.self,
            for: .watchProviders(movieID: 43, regionCode: "DE"), now: now)
        #expect(absent == nil)
        let positive = await repository.cachedPlanningProviders(for: 42, regionCode: "DE", now: now)
        #expect(positive.outcome == .offers)
    }

    @Test func successfulCountryWithoutOfferArraysIsConfirmedEmptyAndRegionKeysStaySeparate() async throws {
        let resources = DataSafetyResources(component: "planning-provider-empty")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: store)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let empty = try await repository.planningProviders(for: 42, regionCode: "DE", now: now) { _, _ in
            .init(link: "https://example.com/de", flatrate: nil, ads: nil, free: nil, rent: [], buy: [])
        }
        #expect(empty.outcome == .noOffers)
        let other = await repository.cachedPlanningProviders(for: 42, regionCode: "US", now: now)
        #expect(other.outcome == .unknown)
        #expect(other.status == .missing)
        let stale = await repository.cachedPlanningProviders(for: 42, regionCode: "DE", now: now.addingTimeInterval(7 * 3600))
        #expect(stale.status == .stale)
        #expect(!stale.isConfirmedFresh)
    }

    @Test func filesystemWriteFailureIsReportedAsCacheFailureWithoutPublishingFacts() async throws {
        let resources = DataSafetyResources(component: "planning-facts-storage-failure")
        defer { try? resources.dispose() }
        try FileManager.default.createDirectory(at: resources.rootURL, withIntermediateDirectories: true)
        let blocker = resources.rootURL.appendingPathComponent("blocked-metadata-root")
        let cache = TMDbMetadataCacheFileStore(baseDirectory: blocker)
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: cache),
            transport: .init(facts: { id in
                // The cache was absent at read time. A local file now prevents
                // directory creation at the actual write boundary.
                try Data([0x31]).write(to: blocker)
                return .init(movieID: id, genreIDs: [18], runtimeMinutes: 90)
            }, providers: { _, _ in
                Issue.record("Facts-only storage test unexpectedly requested providers")
                return nil
            }))
        let result = await service.runBatch(movieIDs: [42], consumerID: UUID())
        #expect(result.results[42]?.facts == nil)
        #expect(result.results[42]?.failures.first?.kind == .cacheFailure)
        #expect(try Data(contentsOf: blocker) == Data([0x31]))
    }

    private func bytes(_ resources: DataSafetyResources, key: TMDbMetadataCacheKey) throws -> Data {
        try Data(contentsOf: resources.rootURL.appendingPathComponent("TMDbMetadata").appendingPathComponent(key.fileName))
    }
}
