import Foundation

/// All rating durability, time and cloud seams used by the store. Tests opt out of
/// automatic observers; explicit refresh/flush operations remain available.
@MainActor
struct MovieStoreDependencies {
    let persistence: PersistenceManager
    let defaults: UserDefaults
    let ratingJournal: any RatingMutationJournaling
    let ratingTransport: (any RatingCloudTransport)?
    let ratingTiming: any RatingSyncTiming
    let cloudLoader: (any MovieStoreCloudLoading)?
    let networkIsAvailable: () -> Bool
    let automaticallyStartCloudSync: Bool

    init(
        persistence: PersistenceManager? = nil,
        defaults: UserDefaults? = nil,
        ratingJournal: (any RatingMutationJournaling)? = nil,
        ratingTransport: (any RatingCloudTransport)? = nil,
        ratingTiming: (any RatingSyncTiming)? = nil,
        cloudLoader: (any MovieStoreCloudLoading)? = nil,
        networkIsAvailable: (() -> Bool)? = nil,
        automaticallyStartCloudSync: Bool = true
    ) {
        let persistence = persistence ?? .shared
        self.persistence = persistence
        self.defaults = defaults ?? .standard
        self.ratingJournal = ratingJournal ?? RatingCloudDirtyJournal(rootURL: persistence.rootURL)
        self.ratingTransport = ratingTransport
        self.ratingTiming = ratingTiming ?? SystemRatingSyncTiming()
        self.cloudLoader = cloudLoader
        self.networkIsAvailable = networkIsAvailable ?? { NetworkMonitor.shared.isConnected }
        self.automaticallyStartCloudSync = automaticallyStartCloudSync
    }
}

/// The editor captures this before scheduling asynchronous work. An A → B → A
/// switch is a new activation even though the textual group identifier matches.
nonisolated struct MovieRatingWriteContext: Equatable, Sendable {
    let groupId: String?
    let activationID: UUID
}
