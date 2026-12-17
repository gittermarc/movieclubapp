import Foundation

/// All rating durability, time and cloud seams used by the store. Tests opt out of
/// automatic observers; explicit refresh/flush operations remain available.
@MainActor
struct MovieStoreDependencies {
    let persistence: PersistenceManager
    let defaults: UserDefaults
    let ratingJournal: any RatingMutationJournaling
    let movieJournal: MovieCloudDirtyJournal?
    let ratingTransport: (any RatingCloudTransport)?
    let ratingTiming: any RatingSyncTiming
    let cloudLoader: (any MovieStoreCloudLoading)?
    let recoveryLoader: (any MovieCacheRecoveryLoading)?
    let networkIsAvailable: () -> Bool
    let automaticallyStartCloudSync: Bool
    /// Only automatic reads are delegated to the app coordinator. Writers,
    /// restored outboxes and reconnect flushes keep their existing ownership.
    let automaticallyLoadInitialCloudData: Bool
    let quickAddEnrichmentQueue: MovieQuickAddEnrichmentQueue?
    let quickAddNow: @MainActor () -> Date
    let optionalMetadataService: OptionalMovieMetadataService?
    let automaticallyEnrichMovieMetadata: Bool
    let optionalMetadataIsAllowed: @MainActor () -> Bool
    let optionalMetadataSeedSink: @MainActor ([PersonPopularityStore.Seed], Date) -> Void
    private let isolatedResources: DataSafetyResources?

    init(
        persistence: PersistenceManager? = nil,
        defaults: UserDefaults? = nil,
        ratingJournal: (any RatingMutationJournaling)? = nil,
        movieJournal: MovieCloudDirtyJournal? = nil,
        ratingTransport: (any RatingCloudTransport)? = nil,
        ratingTiming: (any RatingSyncTiming)? = nil,
        cloudLoader: (any MovieStoreCloudLoading)? = nil,
        recoveryLoader: (any MovieCacheRecoveryLoading)? = nil,
        networkIsAvailable: (() -> Bool)? = nil,
        automaticallyStartCloudSync: Bool = true,
        automaticallyLoadInitialCloudData: Bool = true,
        quickAddEnrichmentQueue: MovieQuickAddEnrichmentQueue? = nil,
        quickAddNow: @escaping @MainActor () -> Date = { Date() },
        optionalMetadataService: OptionalMovieMetadataService? = nil,
        automaticallyEnrichMovieMetadata: Bool = true,
        optionalMetadataIsAllowed: (@MainActor () -> Bool)? = nil,
        optionalMetadataSeedSink: (@MainActor ([PersonPopularityStore.Seed], Date) -> Void)? = nil
    ) {
        let needsFallback = persistence == nil || defaults == nil
        let resources = DataSafetyRuntime.requiresIsolation && needsFallback ? DataSafetyResources(component: "movies") : nil
        isolatedResources = resources
        let persistence = persistence ?? resources?.persistence ?? .shared
        self.persistence = persistence
        self.defaults = defaults ?? resources?.defaults ?? DataSafetyRuntime.defaults
        self.ratingJournal = ratingJournal ?? RatingCloudDirtyJournal(rootURL: persistence.rootURL)
        self.movieJournal = movieJournal
        self.ratingTransport = ratingTransport
        self.ratingTiming = ratingTiming ?? SystemRatingSyncTiming()
        self.cloudLoader = cloudLoader
        self.recoveryLoader = recoveryLoader
        self.networkIsAvailable = networkIsAvailable ?? {
            DataSafetyRuntime.allowsLiveServices && NetworkMonitor.shared.isConnected
        }
        self.automaticallyStartCloudSync = automaticallyStartCloudSync && DataSafetyRuntime.allowsLiveServices
        self.automaticallyLoadInitialCloudData = automaticallyLoadInitialCloudData
        self.quickAddEnrichmentQueue = quickAddEnrichmentQueue
        self.quickAddNow = quickAddNow
        self.optionalMetadataService = optionalMetadataService
        self.automaticallyEnrichMovieMetadata = automaticallyEnrichMovieMetadata
            && (optionalMetadataService != nil || DataSafetyRuntime.allowsLiveServices)
        self.optionalMetadataIsAllowed = optionalMetadataIsAllowed ?? {
            optionalMetadataService != nil || DataSafetyRuntime.allowsLiveServices
        }
        self.optionalMetadataSeedSink = optionalMetadataSeedSink ?? { seeds, observedAt in
            guard DataSafetyRuntime.allowsLiveServices else { return }
            PersonPopularityStore.shared.ingestPopularity(seeds: seeds, observedAt: observedAt)
        }
    }
}

/// The editor captures this before scheduling asynchronous work. An A → B → A
/// switch is a new activation even though the textual group identifier matches.
nonisolated struct MovieRatingWriteContext: Equatable, Sendable {
    let groupId: String?
    let activationID: UUID
}
