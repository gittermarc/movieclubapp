import Foundation

/// Only public plans and collection filters. Club evidence has its own generation.
nonisolated struct MovieSearchDiscoveryInput: Equatable, Sendable {
    let watchedKeys: Set<String>
    let backlogKeys: Set<String>
    let watchedIDs: Set<Int>
    let backlogIDs: Set<Int>
    private(set) var seedPlan: MovieDiscoverySeedPlan
    var seedIDs: [Int] { seedPlan.ids }
    var seedTitles: [String] { seedPlan.titles }
    let regionCode: String?
    let providerIDs: Set<Int>
    let limitPerShelf: Int

    static func request(watched: [Movie], backlog: [Movie], region: String?,
                        providers: Set<Int>, seedPlan: MovieDiscoverySeedPlan? = nil) -> MovieDiscoveryRequest {
        MovieDiscoveryRequest(existingWatched: watched, existingBacklog: backlog,
            localWatchedKeys: Set(watched.map(MovieSearchMapper.key(for:))),
            localBacklogKeys: Set(backlog.map(MovieSearchMapper.key(for:))),
            regionCode: region, preferredProviderIDs: providers, seedPlan: seedPlan)
    }

    func removingSeedTitles() -> Self {
        var copy = self
        copy.seedPlan = MovieDiscoverySeedPlan(removingTitlesFrom: seedPlan)
        return copy
    }

    func hasSameFilters(as other: Self) -> Bool {
        regionCode == other.regionCode && providerIDs == other.providerIDs && limitPerShelf == other.limitPerShelf
            && watchedIDs == other.watchedIDs && backlogIDs == other.backlogIDs
            && watchedKeys == other.watchedKeys && backlogKeys == other.backlogKeys
    }

    func accepts(_ other: Self, for kind: MovieDiscoveryShelfKind) -> Bool {
        hasSameFilters(as: other) && (kind != .personalizedRecommendations || seedIDs == other.seedIDs)
    }

    init(request: MovieDiscoveryRequest) {
        watchedKeys = request.localWatchedKeys.union(request.existingWatched.map(MovieSearchMapper.key(for:)))
        backlogKeys = request.localBacklogKeys.union(request.existingBacklog.map(MovieSearchMapper.key(for:)))
        watchedIDs = Set(request.existingWatched.compactMap(\.tmdbId))
        backlogIDs = Set(request.existingBacklog.compactMap(\.tmdbId))
        seedPlan = request.seedPlan
        regionCode = request.regionCode
        providerIDs = request.preferredProviderIDs
        limitPerShelf = request.limitPerShelf
    }
}
