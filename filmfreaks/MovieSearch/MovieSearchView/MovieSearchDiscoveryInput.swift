import Foundation

/// Only inputs that change existing membership filtering or discovery seeds.
/// Rating edits invalidate discovery when they change the existing seed order.
nonisolated struct MovieSearchDiscoveryInput: Equatable, Sendable {
    let watchedKeys: Set<String>
    let backlogKeys: Set<String>
    let watchedIDs: Set<Int>
    let backlogIDs: Set<Int>
    let seedIDs: [Int]
    let seedTitles: [String]
    let regionCode: String?
    let providerIDs: Set<Int>
    let limitPerShelf: Int

    init(request: MovieDiscoveryRequest) {
        watchedKeys = request.localWatchedKeys.union(request.existingWatched.map(MovieSearchMapper.key(for:)))
        backlogKeys = request.localBacklogKeys.union(request.existingBacklog.map(MovieSearchMapper.key(for:)))
        watchedIDs = Set(request.existingWatched.compactMap(\.tmdbId))
        backlogIDs = Set(request.existingBacklog.compactMap(\.tmdbId))
        let seeds = MovieDiscoverySeedBuilder.seedMovies(from: request.existingWatched).prefix(3)
        seedIDs = seeds.compactMap(\.tmdbId)
        seedTitles = seeds.map(\.title)
        regionCode = request.regionCode
        providerIDs = request.preferredProviderIDs
        limitPerShelf = request.limitPerShelf
    }
}
