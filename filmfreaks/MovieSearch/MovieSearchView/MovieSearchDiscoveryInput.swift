import Foundation

/// Only inputs that change existing membership filtering or discovery seeds.
/// Rating edits invalidate discovery when they change the existing seed order.
nonisolated struct MovieSearchDiscoveryInput: Equatable, Sendable {
    let watchedKeys: Set<String>
    let backlogKeys: Set<String>
    let watchedIDs: Set<Int>
    let backlogIDs: Set<Int>
    let seedPlan: MovieDiscoverySeedPlan
    var seedIDs: [Int] { seedPlan.ids }
    var seedTitles: [String] { seedPlan.titles }
    let regionCode: String?
    let providerIDs: Set<Int>
    let limitPerShelf: Int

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
