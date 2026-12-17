import Foundation
import Testing
@testable import filmfreaks

struct MovieDiscoveryProvenanceCacheTests {
    @Test(arguments: [false, true])
    func legacyFileRemainsReadableAndGenericUntilRefresh(negative: Bool) async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let bytes = try disk.writeLegacy(negative: negative)
        let request = disk.request(title: "Private replacement")
        let value = try await disk.cachedValue(request)
        #expect(value.shelf.results.map(\.id) == (negative ? [] : [70]))
        #expect(value.shelf.results.first?.genre_ids == nil)
        #expect(value.shelf.freshness == .fresh)
        #expect(value.shelf.seedTitle == nil)
        #expect(value.shelf.origins.isEmpty)
        #expect(value.shelf.subtitle == "Aus eurer Filmhistorie abgeleitet")
        let publicPool = try #require(value.unfilteredResponse)
        let encoded = try JSONEncoder().encode(publicPool)
        #expect(!String(decoding: encoded, as: UTF8.self).contains("Private"))
        #expect(value.freshUntil == disk.now.addingTimeInterval(negative ? 21_600 : 86_400))
        #expect(value.usableUntil == disk.now.addingTimeInterval(negative ? 86_400 : 604_800))
        let retained = try Data(contentsOf: disk.file(for: request))
        #expect(retained == bytes)
    }

    @Test func forceRefreshReplacesForeignTitleWithPublicEvidenceAndProjectsEachLocalTitle() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        _ = try disk.writeLegacy(negative: false)
        let request = disk.request(title: "Private first")
        let writer = disk.service { _, _ in
            let result = TMDbMovieResult(id: 80, title: "Public", release_date: nil,
                                         vote_average: 7, poster_path: nil)
            return TMDbSearchResponse(page: 1, results: [result], total_pages: 1, total_results: 1)
        }
        let load = await writer.loadShelves(request: request, kinds: [.personalizedRecommendations],
                                            forceRefresh: true)
        let shelf = try #require(load.shelves.first)
        let expected = MovieDiscoveryOrigin(movieID: 80, seedID: 42, source: .recommendations, position: 1)
        #expect(shelf.origins == [expected])
        #expect(shelf.seedTitle == "Private first")
        let bytes = try Data(contentsOf: disk.file(for: request))
        let json = try disk.payloadJSON(for: request)
        #expect(json.contains("Public"))
        #expect(!json.contains("seedTitle"))
        #expect(!json.contains("Private"))
        #expect(!String(decoding: bytes, as: UTF8.self).contains("Private"))
        let second = try await disk.cachedValue(disk.request(title: "Private second"))
        #expect(second.shelf.seedTitle == "Private second")
        #expect(second.shelf.origins == shelf.origins)
        #expect(second.shelf.results == shelf.results)
    }

    @Test func overlappingPageEvidenceAndUnfilteredCandidatesSurviveFreshServiceAndStore() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let request = MovieDiscoveryOriginFixture.request(limit: 1)
        let service = disk.service { seed, _ in
            let hits = MovieDiscoveryOriginFixture.hits(for: seed)
            return TMDbSearchResponse(page: 1, results: hits, total_pages: 1, total_results: hits.count)
        }
        defer { withExtendedLifetime(service) {} }
        let expected = MovieDiscoveryOriginFixture.origins
        let stream = await service.events(request: request, kinds: [.personalizedRecommendations])
        var network: MovieDiscoveryShelfValue?
        for await event in stream {
            if case .loaded(let value) = event { network = value }
        }
        let loaded = try #require(network)
        let raw = try #require(loaded.unfilteredResponse)
        let origins = try #require(raw.origins)
        #expect(origins.count == 6)
        #expect(Set(origins) == Set(expected))
        #expect(raw.results.map(\.id) == [201, 202, 203, 204])
        #expect(raw.results.first?.genre_ids == [28, 12])
        #expect(loaded.shelf.results.map(\.id) == [201])
        #expect(loaded.shelf.origins.count == 2)
        #expect(loaded.shelf.seedTitle == nil)
        let json = try disk.payloadJSON(for: request)
        for marker in ["Testfilm", "Noch einmal ansehen", "kino-nord", "Lea", "ratings", "reviewerId"] {
            #expect(!json.contains(marker))
        }
        let cached = try await disk.cachedValue(MovieDiscoveryOriginFixture.request())
        #expect(cached.unfilteredResponse == raw)
        #expect(cached.shelf.results == raw.results)
        #expect(Set(cached.shelf.origins) == Set(expected))
        #expect(cached.shelf.seedTitle == nil)
    }

    @Test func malformedOrUnrelatedEvidenceNeverAttributesAnOtherwiseReadableHit() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let request = disk.request(title: "Private")
        let valid = #"{"movieID":70,"seedID":42,"source":"recommendations","position":1}"#
        let mismatched = #"{"movieID":70,"seedID":43,"source":"recommendations","position":1}"#
        let invalid = #"{"movieID":70,"seedID":42,"source":"similar","position":0}"#
        for (plan, origins) in [(42, #""unknown""#), (43, "[\(mismatched)]"),
                                (42, "[\(mismatched)]"), (42, "[\(invalid)]"), (42, "[\(valid),\(mismatched)]")] {
            let extra = ",\"seedIDs\":[\(plan)],\"origins\":\(origins)"
            let bytes = try disk.writeLegacy(negative: false, extra: extra)
            let value = try await disk.cachedValue(request)
            #expect(value.shelf.results.map(\.id) == [70])
            #expect(value.unfilteredResponse?.origins == nil)
            #expect(value.shelf.origins.isEmpty)
            #expect(value.shelf.seedTitle == nil)
            #expect(value.shelf.subtitle == "Aus eurer Filmhistorie abgeleitet")
            let retained = try Data(contentsOf: disk.file(for: request))
            #expect(retained == bytes)
        }
    }
}
