import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class MovieRatingIntegrationCloudLoader: MovieStoreCloudLoading {
    var movieSnapshot = MovieStoreCloudMovieSnapshot(entries: [], deletedMovieIDs: [], isFullSnapshot: true)
    var ratingSnapshot = MovieStoreCloudRatingSnapshot(ratingsByMovieId: [:], deletedKeys: [], isFullSnapshot: true)
    var ratingError: (any Error)?
    var holdMovies = false
    private(set) var requestedGroups: [String?] = []
    private(set) var uploadedMovies: [[CloudMovieEntry]] = []
    private(set) var invalidatedGroups: [String?] = []
    private(set) var discardedGroups: [String?] = []
    private var movieContinuation: CheckedContinuation<MovieStoreCloudMovieSnapshot, any Error>?

    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode { .legacy }

    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot {
        requestedGroups.append(groupId)
        if holdMovies {
            return try await withCheckedThrowingContinuation {
                (continuation: CheckedContinuation<MovieStoreCloudMovieSnapshot, any Error>) in
                movieContinuation = continuation
            }
        }
        return movieSnapshot
    }

    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot {
        if let ratingError { throw ratingError }
        return ratingSnapshot
    }

    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws {
        uploadedMovies.append(entries)
    }

    func invalidateBaseline(forGroupId groupId: String?) { invalidatedGroups.append(groupId) }
    func discardBaseline(forGroupId groupId: String?) { discardedGroups.append(groupId) }

    func finishMovies(_ snapshot: MovieStoreCloudMovieSnapshot) {
        let continuation = movieContinuation
        movieContinuation = nil
        continuation?.resume(returning: snapshot)
    }

    func cancelPendingRead() {
        let continuation = movieContinuation
        movieContinuation = nil
        continuation?.resume(throwing: CancellationError())
    }
}

@MainActor
final class MovieRatingIntegrationNetwork {
    var online = false
}

/// Each fixture has an isolated application-support root and defaults suite.
/// A second store restores from disk and a fresh in-memory mutation queue.
@MainActor
final class MovieRatingIntegrationFixture {
    let rootURL: URL
    let defaultsName: String
    let defaults: UserDefaults
    let persistence: PersistenceManager
    let fileAccess: PersistenceCheckpointTestFileAccess
    let journal: RatingCoordinatorTestJournal
    let cloud = RatingCoordinatorTestTransport()
    let clock = RatingCoordinatorTestClock()
    let loader = MovieRatingIntegrationCloudLoader()
    let network = MovieRatingIntegrationNetwork()
    let movie: Movie
    let reviewerID = UUID()
    private var stores: [MovieStore] = []

    init(groupId: String? = nil, ratings: [Rating] = []) throws {
        rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defaultsName = "MovieRatingIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: defaultsName) else {
            throw RatingCoordinatorTestJournal.Failure.write
        }
        self.defaults = defaults
        fileAccess = PersistenceCheckpointTestFileAccess()
        persistence = PersistenceManager(
            baseDir: rootURL, userDefaults: defaults, debounceSeconds: 600, fileAccess: fileAccess
        )
        journal = RatingCoordinatorTestJournal(rootURL: rootURL)
        movie = Movie(title: "Arrival", year: "2016", ratings: ratings)
        defaults.set(groupId, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try persistence.saveMoviesImmediately([movie], groupId: groupId)
        try persistence.saveBacklogMoviesImmediately([], groupId: groupId)
        loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: [CloudMovieEntry(movie: movie, isBacklog: false)],
            deletedMovieIDs: [], isFullSnapshot: true
        )
        loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [movie.id: ratings], deletedKeys: [], isFullSnapshot: true
        )
    }

    func makeStore(useCloud: Bool = true) -> MovieStore {
        let dependencies = MovieStoreDependencies(
            persistence: persistence, defaults: defaults, ratingJournal: journal,
            ratingTransport: cloud, ratingTiming: clock, cloudLoader: loader,
            networkIsAvailable: { [network] in network.online }, automaticallyStartCloudSync: false
        )
        let store = MovieStore(useCloud: useCloud, dependencies: dependencies)
        stores.append(store)
        return store
    }

    func rating(_ comment: String, updatedAt: Date? = nil) -> Rating {
        Rating(reviewerId: reviewerID, reviewerName: "Marc", scores: [.action: 3], comment: comment, updatedAt: updatedAt)
    }

    func coordinator(_ store: MovieStore) throws -> RatingCloudSyncCoordinator {
        try #require(store.ratingSyncCoordinator)
    }

    func pending(_ store: MovieStore, groupId: String? = nil) throws -> [RatingJournalEntry] {
        try coordinator(store).pendingEntries(groupId: groupId)
    }

    func mutation(_ store: MovieStore, groupId: String? = nil) throws -> RatingCloudMutation {
        let entries = try pending(store, groupId: groupId)
        return try #require(entries.first).mutation
    }

    func flush(_ store: MovieStore) async throws {
        let coordinator = try coordinator(store)
        await coordinator.flushNow()
    }

    func comment(in store: MovieStore) -> String? { store.movies.first?.ratings.first?.comment }

    func cleanup() {
        for store in stores { store.ratingSyncCoordinator?.cancelScheduledFlush() }
        cloud.handler = nil
        cloud.releaseAll()
        loader.cancelPendingRead()
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
        defaults.removePersistentDomain(forName: defaultsName)
        try? FileManager.default.removeItem(at: rootURL)
    }
}
