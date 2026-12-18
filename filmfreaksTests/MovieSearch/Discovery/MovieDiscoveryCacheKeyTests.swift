import Foundation
import Testing
@testable import filmfreaks

struct MovieDiscoveryCacheKeyTests {

    @Test func personalRequestsReusePublicKeysAndOnlyAnExplicitClubChoiceBuildsClubSeeds() throws {
        typealias Club = MovieTasteClubFixture
        let watched = Club.personalHistory
        let source = try Club.source(watched)
        func personal(_ user: User) throws -> MovieDiscoveryRequest {
            let choice = try #require(source.personalRecommendations(for: user.id))
            return MovieDiscoveryRequest(existingWatched: watched, existingBacklog: [],
                localWatchedKeys: [], localBacklogKeys: [], regionCode: "DE",
                preferredProviderIDs: [8], seedPlan: choice.plan)
        }
        let club = request(existingWatched: watched, preferredProviderIDs: [8])
        let jan = try personal(Club.strict)
        let mira = try personal(Club.generous)
        let lea = try personal(Club.frequent)
        let noa = try personal(Club.quiet)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let input = MovieSearchDiscoveryInput(request: jan)
        #expect(input.seedIDs == [11, 12])
        #expect(input == MovieSearchDiscoveryInput(request: mira))
        #expect(input.accepts(MovieSearchDiscoveryInput(request: lea), for: kind) == false)
        #expect(jan.transport(for: kind) == mira.transport(for: kind))
        #expect(jan.transport(for: kind).seedIDs == [11, 12])
        #expect(lea.transport(for: kind).seedIDs == [13])
        #expect(noa.transport(for: kind).seedIDs.isEmpty)
        #expect(club.seedPlan.ids.count == 3)
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: jan)
        #expect(key.rawValue == "v1|discovery|profile-personalizedRecommendations|variant-seeds-11-12")
        #expect(key == MovieDiscoveryCacheKey.cacheKey(kind: kind, request: mira))
        #expect(key != MovieDiscoveryCacheKey.cacheKey(kind: kind, request: lea))
        #expect(MovieDiscoveryCacheKey.cacheKey(kind: kind, request: noa).variant == "no-seeds")
        for other in MovieDiscoveryShelfKind.allCases where other != kind {
            for value in [club, mira, lea, noa] {
                #expect(input.accepts(MovieSearchDiscoveryInput(request: value), for: other))
                #expect(jan.transport(for: other) == value.transport(for: other))
            }
        }
    }

    @Test func nowPlayingKeyIncludesNormalizedRegion() {
        let key = MovieDiscoveryCacheKey.cacheKey(
            kind: .nowPlaying,
            request: request(regionCode: "de")
        )

        #expect(key.namespace == "discovery")
        #expect(key.profileName == MovieDiscoveryShelfKind.nowPlaying.rawValue)
        #expect(key.regionCode == "DE")
    }

    @Test func personalizedKeyIncludesSeedIDs() {
        let watched = [
            Movie(title: "Seed One", year: "2020", watchedDate: Date(timeIntervalSince1970: 200), tmdbId: 42),
            Movie(title: "Seed Two", year: "2021", watchedDate: Date(timeIntervalSince1970: 100), tmdbId: 84)
        ]
        let key = MovieDiscoveryCacheKey.cacheKey(
            kind: .personalizedRecommendations,
            request: request(existingWatched: watched)
        )

        #expect(key.variant?.hasPrefix("seeds-") == true)
        #expect(key.variant?.contains("42") == true)
        #expect(key.variant?.contains("84") == true)
    }

    @Test func planPreservesOrderAndTitlesOfTheFirstThreeDistinctValidIDs() {
        let watched = [
            film(1, nil), film(2, 0), film(3, -1), film(4, 42), film(5, 42),
            film(6, 84), film(7, 7), film(8, 9)
        ]
        let source = request(existingWatched: watched)
        let input = MovieSearchDiscoveryInput(request: source)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let transport = source.transport(for: kind)
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, transport: transport)

        #expect(source.seedPlan.ids == [42, 84, 7])
        #expect(source.seedPlan.titles == ["Film 4", "Film 6", "Film 7"])
        #expect(input.seedPlan == source.seedPlan)
        #expect(transport.seedIDs == [42, 84, 7])
        for other in MovieDiscoveryShelfKind.allCases where other != kind {
            #expect(source.transport(for: other).seedIDs.isEmpty)
        }
        #expect(key.rawValue == "v1|discovery|profile-personalizedRecommendations|variant-seeds-42-84-7")
        #expect(key == MovieDiscoveryCacheKey.cacheKey(kind: kind, request: source))

        var reordered = watched
        reordered[6].watchedDate = Date(timeIntervalSince1970: 110)
        let changed = request(existingWatched: reordered)
        #expect(MovieSearchDiscoveryInput(request: changed) != input)
        #expect(MovieDiscoveryCacheKey.cacheKey(kind: kind, request: changed).variant == "seeds-7-42-84")
    }

    @Test func onlyPlannedTitleChangesAffectInputWhenMembershipKeysStayEqual() {
        let watched = [film(1, 42), film(2, 84), film(3, 7), film(4, 9)]
        let source = request(existingWatched: watched)
        let input = MovieSearchDiscoveryInput(request: source)
        var renamed = watched
        renamed[3].title = "FILM 4"
        #expect(MovieSearchDiscoveryInput(request: request(existingWatched: renamed)) == input)

        renamed[0].title = "FILM 1"
        let changed = request(existingWatched: renamed)
        let changedInput = MovieSearchDiscoveryInput(request: changed)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        #expect(changedInput.watchedKeys == input.watchedKeys)
        #expect(changedInput != input)
        #expect(changed.transport(for: kind) == source.transport(for: kind))
        #expect(MovieDiscoveryCacheKey.cacheKey(kind: kind, request: changed)
            == MovieDiscoveryCacheKey.cacheKey(kind: kind, request: source))
    }

    @Test func emptyPlanAndOtherShelvesPreservePublicVariantsAndTransportBoundaries() {
        let source = request(
            existingWatched: [film(1, 0), film(2, -1), film(3, nil)],
            regionCode: " de ", preferredProviderIDs: [119, 8, 0, -1]
        )
        #expect(source.seedPlan.ids.isEmpty)
        #expect(source.seedPlan.titles.isEmpty)
        let variants: [(MovieDiscoveryShelfKind, String)] = [
            (.personalizedRecommendations, "v1|discovery|profile-personalizedRecommendations|variant-no-seeds"),
            (.preferredProviders, "v1|discovery|region-DE|profile-preferredProviders|variant-providers-8-119-flatrate-free-ads"),
            (.trending, "v1|discovery|profile-trending|variant-week"),
            (.topRated, "v1|discovery|profile-topRated"),
            (.nowPlaying, "v1|discovery|region-DE|profile-nowPlaying"),
            (.popular, "v1|discovery|profile-popular")
        ]
        for (kind, expected) in variants {
            let transport = source.transport(for: kind)
            let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, transport: transport)
            let usesRegion = kind == .preferredProviders || kind == .nowPlaying
            #expect(transport.regionCode == (usesRegion ? "DE" : nil))
            #expect(transport.preferredProviderIDs == (kind == .preferredProviders ? [8, 119] : []))
            #expect(transport.seedIDs.isEmpty)
            #expect(key.rawValue == expected)
            #expect(key == MovieDiscoveryCacheKey.cacheKey(kind: kind, request: source))
        }
        let empty = MovieDiscoveryCacheKey.cacheKey(kind: .preferredProviders, request: request())
        #expect(empty.variant == "no-providers")
    }

    private func film(_ key: UInt8, _ tmdbID: Int?) -> Movie {
        Movie(
            id: MovieTasteClubFixture.id(key), title: "Film \(key)", year: "2025",
            watchedDate: Date(timeIntervalSince1970: 100 - TimeInterval(key)), tmdbId: tmdbID
        )
    }

    private func request(
        existingWatched: [Movie] = [], regionCode: String? = "DE", preferredProviderIDs: Set<Int> = []
    ) -> MovieDiscoveryRequest {
        MovieDiscoveryRequest(
            existingWatched: existingWatched,
            existingBacklog: [],
            localWatchedKeys: [],
            localBacklogKeys: [],
            regionCode: regionCode,
            preferredProviderIDs: preferredProviderIDs
        )
    }
}
