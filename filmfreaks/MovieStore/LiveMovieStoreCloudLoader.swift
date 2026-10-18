import Foundation
import CloudKit

@MainActor
final class LiveMovieStoreCloudLoader: MovieStoreCloudLoading, MovieCacheRecoveryLoading {
    let movieStore: CloudKitMovieStore
    let ratingStore: CloudKitRatingStore?
    private var tokenCheckpoint = MovieCloudBaselineTokenCheckpoint()
    private let recoveryLoader: MovieCacheRecoveryLoader

    init(
        movieStore: CloudKitMovieStore, ratingStore: CloudKitRatingStore?,
        defaults: UserDefaults = DataSafetyRuntime.defaults
    ) {
        self.movieStore = movieStore
        self.ratingStore = ratingStore
        recoveryLoader = MovieCacheRecoveryLoader(
            reader: CloudKitMovieCacheRecoveryReader(movieStore: movieStore, ratingStore: ratingStore),
            defaults: defaults
        )
    }

    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode {
        guard let groupId = CloudKitRouting.normalizedGroupId(groupId) else { return .legacy }
        if GroupContextStore.context(forGroupId: groupId) != nil { return .zone }
        if CloudKitRouting.requiresGroupContext(for: groupId) {
            throw CloudKitRoutingError.groupContextNotReady(groupId: groupId)
        }
        return .legacy
    }

    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot {
        switch try mode(forGroupId: groupId) {
        case .zone:
            let changes = try await movieStore.fetchMovieChanges(forGroupId: groupId, deferTokenCommit: true)
            if let commit = changes.commitToken {
                tokenCheckpoint.append(groupId: groupId, commit: commit)
            }
            return MovieStoreCloudMovieSnapshot(
                entries: changes.changed, deletedMovieIDs: changes.deletedMovieIDs,
                isFullSnapshot: changes.isInitial
            )
        case .legacy:
            return MovieStoreCloudMovieSnapshot(
                entries: try await movieStore.fetchMovies(forGroupId: groupId),
                deletedMovieIDs: [], isFullSnapshot: true
            )
        }
    }

    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot {
        guard let ratingStore else {
            return MovieStoreCloudRatingSnapshot(ratingsByMovieId: [:], deletedKeys: [], isFullSnapshot: false)
        }
        switch try mode(forGroupId: groupId) {
        case .zone:
            let changes = try await ratingStore.fetchRatingChanges(forGroupId: groupId, deferTokenCommit: true)
            if let commit = changes.commitToken {
                tokenCheckpoint.append(groupId: groupId, commit: commit)
            }
            return MovieStoreCloudRatingSnapshot(
                ratingsByMovieId: changes.changedByMovieId, deletedKeys: changes.deletedKeys,
                isFullSnapshot: changes.isInitial
            )
        case .legacy:
            return MovieStoreCloudRatingSnapshot(
                ratingsByMovieId: try await ratingStore.fetchRatings(forGroupId: groupId, movieIds: movieIds),
                deletedKeys: [], isFullSnapshot: true
            )
        }
    }

    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws {
        let items = entries.map { entry in
            var movie = entry.movie
            movie.groupId = groupId
            movie.ratings = []
            return (movie, entry.isBacklog)
        }
        try await movieStore.modifyBatch(saveItems: items, deleteIDs: [], groupIdForDeletes: groupId)
    }

    func invalidateBaseline(forGroupId groupId: String?) {
        tokenCheckpoint.discard(groupId: groupId)
        guard let groupId = CloudKitRouting.normalizedGroupId(groupId),
              let context = GroupContextStore.context(forGroupId: groupId) else { return }
        let scope: CloudKitZoneChangeTokenStore.Scope = context.scope == .shared ? .shared : .private
        let zone = CKRecordZone.ID(zoneName: context.zoneName, ownerName: context.ownerName)
        for namespace in ["movies", "ratings"] {
            CloudKitZoneChangeTokenStore.clear(namespace: namespace, scope: scope, zoneID: zone)
        }
    }

    func commitBaseline(forGroupId groupId: String?) {
        tokenCheckpoint.commit(groupId: groupId)
    }

    func discardBaseline(forGroupId groupId: String?) {
        tokenCheckpoint.discard(groupId: groupId)
    }

    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot {
        try await recoveryLoader.fetchFullSnapshot(forGroupId: groupId)
    }

    func validateRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        try recoveryLoader.validateRecoverySnapshot(snapshot, forGroupId: groupId)
    }

    func commitRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        try recoveryLoader.commitRecoverySnapshot(snapshot, forGroupId: groupId)
    }
}
