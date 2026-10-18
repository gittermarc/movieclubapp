import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class CacheRecoveryTestLoader: MovieCacheRecoveryLoading {
    enum Failure: Error { case ratingsRead, checkpointCommit, changedCheckpoint }

    let defaults: UserDefaults
    var entries: [CloudMovieEntry] = []
    var ratingsByMovieID: [UUID: [Rating]] = [:]
    var ratingsAreFull = true
    var holdRead = false
    var readError: (any Error)?
    var commitError: (any Error)?
    private(set) var requestedGroups: [String?] = []
    private(set) var committedGroups: [String?] = []
    private var readContinuation: CheckedContinuation<MovieCacheRecoverySnapshot, any Error>?
    private var readID: UUID?
    private var heldSnapshot: MovieCacheRecoverySnapshot?

    init(defaults: UserDefaults) { self.defaults = defaults }

    static func tokenKey(_ groupID: String?) -> String {
        "CacheRecoveryTest.checkpoint.\(GroupScopedStorage.syncGroupKey(for: groupID))"
    }

    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot {
        requestedGroups.append(groupId)
        let token = MovieCacheRecoveryTokenUpdate(
            key: Self.tokenKey(groupId), originalData: defaults.data(forKey: Self.tokenKey(groupId)),
            replacementData: Data("full-read-checkpoint".utf8)
        )
        let snapshot = MovieCacheRecoverySnapshot(
            entries: entries,
            ratings: MovieStoreCloudRatingSnapshot(
                ratingsByMovieId: ratingsByMovieID, deletedKeys: [], isFullSnapshot: ratingsAreFull
            ),
            checkpoint: MovieCacheRecoveryCheckpoint(
                groupKey: GroupScopedStorage.syncGroupKey(for: groupId), route: .legacy(groupId: groupId),
                tokenUpdates: [token]
            )
        )
        if holdRead {
            let id = UUID()
            readID = id
            heldSnapshot = snapshot
            return try await withTaskCancellationHandler {
                try Task.checkCancellation()
                return try await withCheckedThrowingContinuation { continuation in
                    if Task.isCancelled {
                        continuation.resume(throwing: CancellationError())
                    } else {
                        readContinuation = continuation
                    }
                }
            } onCancel: { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, self.readID == id else { return }
                    self.cancelPendingRead()
                }
            }
        }
        if let readError { throw readError }
        return snapshot
    }

    func validateRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        guard let checkpoint = snapshot.checkpoint,
              checkpoint.groupKey == GroupScopedStorage.syncGroupKey(for: groupId) else {
            throw Failure.changedCheckpoint
        }
        for update in checkpoint.tokenUpdates {
            guard defaults.data(forKey: update.key) == update.originalData else {
                throw Failure.changedCheckpoint
            }
        }
    }

    func commitRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        try validateRecoverySnapshot(snapshot, forGroupId: groupId)
        if let commitError { throw commitError }
        for update in snapshot.checkpoint?.tokenUpdates ?? [] {
            defaults.set(update.replacementData, forKey: update.key)
        }
        committedGroups.append(groupId)
    }

    func waitForRequest() async throws {
        try await dataSafetyEventually("The recovery full read did not start before its deadline.") {
            !self.requestedGroups.isEmpty
        }
    }

    func completeRead() {
        guard let continuation = readContinuation else { return }
        readContinuation = nil
        readID = nil
        if let readError { continuation.resume(throwing: readError) }
        else if let heldSnapshot { continuation.resume(returning: heldSnapshot) }
        self.heldSnapshot = nil
    }

    func cancelPendingRead() {
        readContinuation?.resume(throwing: CancellationError())
        readContinuation = nil
        readID = nil
        heldSnapshot = nil
    }
}

/// Uses the actual JSON persistence and journals, with no live transport or actor.
/// A long debounce makes disk writes deterministic; cleanup drains it explicitly.
@MainActor
final class CacheRecoveryStoreFixture {
    let directory: TemporaryDirectory
    let suite: TestUserDefaultsSuite
    let persistence: PersistenceManager
    let ratingJournal: RatingCloudDirtyJournal
    let movieJournal: MovieCloudDirtyJournal
    let loader: CacheRecoveryTestLoader
    private var stores: [MovieStore] = []

    init() throws {
        directory = try TemporaryDirectory(prefix: "movie-cache-recovery")
        suite = try TestUserDefaultsSuite(prefix: "movie-cache-recovery")
        persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: suite.defaults, debounceSeconds: 600
        )
        ratingJournal = RatingCloudDirtyJournal(rootURL: directory.url)
        movieJournal = MovieCloudDirtyJournal(rootURL: directory.url)
        loader = CacheRecoveryTestLoader(defaults: suite.defaults)
    }

    func seed(groupID: String, watched: [Movie], backlog: [Movie] = [], users: [User] = []) throws {
        try persistence.saveMoviesImmediately(watched, groupId: groupID)
        try persistence.saveBacklogMoviesImmediately(backlog, groupId: groupID)
        persistence.saveUsers(users, groupId: groupID)
        persistence.flushPendingWritesForTesting()
        suite.defaults.set(Data("existing-delta-checkpoint".utf8), forKey: CacheRecoveryTestLoader.tokenKey(groupID))
    }

    func makeStore(groupID: String) -> MovieStore {
        suite.defaults.set(groupID, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: suite.defaults, ratingJournal: ratingJournal,
            recoveryLoader: loader, networkIsAvailable: { false }, automaticallyStartCloudSync: false
        ))
        stores.append(store)
        return store
    }

    func bytes(kind: PersistenceManager.Kind, groupID: String) throws -> Data {
        try Data(contentsOf: persistence.fileURLForTesting(kind: kind, groupId: groupID))
    }

    func movieJournalURL(_ groupID: String) -> URL {
        GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: groupID)
    }

    func ratingMutation(movieID: UUID, groupID: String, comment: String) -> RatingCloudMutation {
        let reviewerID = UUID()
        let timestamp = Date(timeIntervalSince1970: 1_700_000_000)
        let rating = Rating(
            reviewerId: reviewerID, reviewerName: "Isoliertes Mitglied", scores: [.action: 3],
            comment: comment, updatedAt: timestamp
        )
        return RatingCloudMutation(
            id: UUID(), key: RatingMutationKey(groupId: groupID, movieId: movieID, reviewerId: reviewerID),
            operation: .upsert, rating: rating, createdAt: timestamp
        )
    }

    func cleanup() {
        for store in stores {
            store.cancelMovieCacheRecovery()
            // Cancelling recovery resumes the app's writers. A fixture instead
            // ends their lifetime before removing the resources they reference.
            store.cloudSyncCoordinator?.pause()
            store.ratingSyncCoordinator?.pause()
        }
        loader.cancelPendingRead()
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
        suite.clear()
        try? directory.remove()
    }
}
