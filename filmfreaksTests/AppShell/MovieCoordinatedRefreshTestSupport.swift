import Foundation
@testable import filmfreaks

@MainActor
final class CoordinatedMovieReadLoader: MovieStoreCloudLoading {
    var snapshot: MovieStoreCloudMovieSnapshot
    var heldRequests: Set<Int> = []
    private(set) var groups: [String?] = []
    private(set) var activeRequests = 0
    private(set) var maximumActiveRequests = 0
    private var continuations: [Int: CheckedContinuation<MovieStoreCloudMovieSnapshot, Error>] = [:]

    init(movie: Movie) {
        snapshot = MovieStoreCloudMovieSnapshot(
            entries: [CloudMovieEntry(movie: movie, isBacklog: false)],
            deletedMovieIDs: [], isFullSnapshot: true
        )
    }

    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode { .legacy }

    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot {
        groups.append(groupId)
        let request = groups.count
        activeRequests += 1
        maximumActiveRequests = max(maximumActiveRequests, activeRequests)
        defer { activeRequests -= 1 }
        if heldRequests.contains(request) {
            return try await withCheckedThrowingContinuation { continuations[request] = $0 }
        }
        return snapshot
    }

    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot {
        MovieStoreCloudRatingSnapshot(ratingsByMovieId: [:], deletedKeys: [], isFullSnapshot: true)
    }

    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws {}

    func finish(_ request: Int, error: Error? = nil) {
        let continuation = continuations.removeValue(forKey: request)
        if let error { continuation?.resume(throwing: error) }
        else { continuation?.resume(returning: snapshot) }
    }

    func cancelPending() {
        let pending = Array(continuations.values)
        continuations.removeAll()
        for continuation in pending { continuation.resume(throwing: CancellationError()) }
    }
}

@MainActor
final class CoordinatedMovieRefreshFixture {
    let resources = DataSafetyResources(component: "coordinated-movie-refresh")
    let movie = Movie(title: "Arrival", year: "2016", ratings: [])
    let loader: CoordinatedMovieReadLoader
    let store: MovieStore

    init() throws {
        loader = CoordinatedMovieReadLoader(movie: movie)
        resources.defaults.set("coordinated-a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try resources.persistence.saveMoviesImmediately([movie], groupId: "coordinated-a")
        try resources.persistence.saveBacklogMoviesImmediately([], groupId: "coordinated-a")
        store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults, cloudLoader: loader,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false
        ))
    }

    func cleanup() {
        loader.cancelPending()
        try? resources.dispose()
    }
}
