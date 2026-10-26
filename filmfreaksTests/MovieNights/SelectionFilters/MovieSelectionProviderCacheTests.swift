import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionProviderCacheTests {
    @Test func cacheOnlyReadsAreMemoizedAndSeparatedByCountry() async {
        let probe = MovieSelectionProviderReadProbe()
        let reader = MovieSelectionProviderCacheReader { id, region in await probe.read(id: id, region: region) }
        let de = await reader.readBatch([42, 42, 43, 0, -1], regionCode: "de")
        let again = await reader.readBatch([43, 42], regionCode: "DE")
        let at = await reader.readBatch([42], regionCode: "AT")
        let invalid = await reader.readBatch([42], regionCode: "ZZ")
        #expect(Set(de.keys) == [42, 43])
        #expect(Set(again.keys) == [42, 43])
        #expect(de[42]?.regionCode == "DE")
        #expect(at[42]?.regionCode == "AT")
        #expect(invalid.isEmpty)
        #expect(await probe.keys == ["42-DE", "43-DE", "42-AT"])
        #expect(await probe.networkCalls == 0)
    }

    @Test func persistedFreshnessUsesTheActualCacheBoundaryAndNeverAnotherCountry() async throws {
        let resources = DataSafetyResources(component: "streaming-freshness-boundary")
        defer { try? resources.dispose() }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: cache)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let provider = TMDbWatchProvider(provider_id: 8, provider_name: "Anbieter", logo_path: nil, display_priority: nil)
        let country = TMDbWatchProvidersCountry(link: nil, flatrate: [provider], ads: nil, free: nil, rent: nil, buy: nil)
        try await cache.writeConfirmedProviders(country, movieID: 42, regionCode: "AT", now: now)
        let reader = MovieSelectionProviderCacheReader { id, region in
            await repository.cachedPlanningProviders(for: id, regionCode: region, now: now)
        }
        let at = await reader.readBatch([42], regionCode: "AT")
        let de = await reader.readBatch([42], regionCode: "DE")
        let facts = try #require(at[42])
        #expect(facts.isConfirmedFresh(at: now))
        #expect(!facts.isConfirmedFresh(at: now.addingTimeInterval(6 * 3600 + 1)))
        #expect(de[42]?.result.status == .missing)
        #expect(de[42]?.result.outcome == .unknown)
        #expect(facts.result.expiresAt == now.addingTimeInterval(6 * 3600))
    }

    @Test func actualStoredExpiryCannotBeExtendedByPolicyInference() async throws {
        let resources = DataSafetyResources(component: "streaming-actual-expiry")
        defer { try? resources.dispose() }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let repository = TMDbMetadataRepository(cacheStore: cache)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let key = TMDbMetadataCacheKey.watchProviders(movieID: 42, regionCode: "DE")
        // A confirmed empty response written with a shorter policy must keep
        // that real expiry when held in an open selection session.
        let empty = TMDbWatchProvidersCountry(link: nil, flatrate: [], ads: nil, free: nil, rent: nil, buy: nil)
        try await cache.writeVerified(empty, for: key,
            policy: .negativeWatchProviders, now: now, isNegative: false,
            providerResult: "successful-response-v1")
        let cached = await repository.cachedPlanningProviders(for: 42, regionCode: "DE", now: now)
        let facts = MovieSelectionProviderFacts(regionCode: "DE", result: cached)
        #expect(facts.isConfirmedFresh(at: now.addingTimeInterval(2 * 3600)))
        #expect(!facts.isConfirmedFresh(at: now.addingTimeInterval(2 * 3600 + 1)))
        #expect(!facts.isConfirmedFresh(at: now.addingTimeInterval(-1)))
    }
}

private actor MovieSelectionProviderReadProbe {
    private(set) var keys: [String] = []
    private(set) var networkCalls = 0

    func read(id: Int, region: String) -> MoviePlanningProvidersResult {
        keys.append("\(id)-\(region)")
        return .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil)
    }
}
