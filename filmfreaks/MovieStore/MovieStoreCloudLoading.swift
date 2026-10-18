import Foundation

enum MovieStoreCloudMode { case zone, legacy }

struct MovieStoreCloudMovieSnapshot {
    let entries: [CloudMovieEntry]
    let deletedMovieIDs: [UUID]
    /// Initial zone requests and legacy queries are authoritative full snapshots.
    let isFullSnapshot: Bool
}

struct MovieStoreCloudRatingSnapshot {
    let ratingsByMovieId: [UUID: [Rating]]
    let deletedKeys: [(movieId: UUID, reviewerKey: String)]
    let isFullSnapshot: Bool
}

/// All Cloud reads used by MovieStore, injectable without a CloudKit account.
@MainActor
protocol MovieStoreCloudLoading {
    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode
    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot
    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot
    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws
    func invalidateBaseline(forGroupId groupId: String?)
    func commitBaseline(forGroupId groupId: String?)
    /// Abandon a stale request without invalidating the persisted group checkpoint.
    func discardBaseline(forGroupId groupId: String?)
}

extension MovieStoreCloudLoading {
    func invalidateBaseline(forGroupId groupId: String?) {}
    func commitBaseline(forGroupId groupId: String?) {}
    func discardBaseline(forGroupId groupId: String?) {}
}
