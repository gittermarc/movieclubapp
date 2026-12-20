//
//  MovieStore.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

import Foundation
internal import SwiftUI
import Combine

struct GroupInfo: Identifiable, Codable, Equatable {
    var id: String
    var name: String?

    var displayName: String {
        if let name, !name.isEmpty { return name }
        return "Gruppe \(id.prefix(6))"
    }
}

@MainActor
class MovieStore: ObservableObject {

    // Both published lists form one snapshot. This in-memory counter lets
    // the library withdraw stale reasons before SwiftUI runs onChange.
    private(set) var libraryRevision: UInt64 = 1

    @Published var movies: [Movie] = [] {
        didSet {
            libraryRevision &+= 1
            handleMoviesDidSet(oldValue: oldValue)
        }
    }

    @Published var backlogMovies: [Movie] = [] {
        didSet {
            libraryRevision &+= 1
            handleBacklogMoviesDidSet(oldValue: oldValue)
        }
    }

    @Published var isSyncing: Bool = false

    // MARK: - Sync transparency (per group)

    /// Number of locally queued changes that still need to be pushed to iCloud.
    @Published var pendingCloudChangesCount: Int = 0

    /// Included in pendingCloudChangesCount; callers must not add this a second time.
    @Published var pendingRatingChangesCount: Int = 0
    @Published var lastRatingSyncError: String?

    /// Timestamp of the last successful sync (fetch or upload) for the current group.
    @Published var lastCloudSyncAt: Date?

    /// Combined movie/rating error; each subsystem clears only its own failures.
    @Published var lastCloudSyncError: String?

    @Published var isRepairingMovieCache = false
    @Published var movieCacheRecoveryState = MovieCacheRecoveryState.idle

    let launchSelection: AppLaunchSelection?
    private var isLoadingSelection = true

    @Published var currentGroupId: String? {
        didSet {
            guard !isLoadingSelection else { return }
            handleCurrentGroupIdDidSet()
        }
    }

    @Published var currentGroupName: String? {
        didSet {
            guard !isLoadingSelection else { return }
            handleCurrentGroupNameDidSet()
        }
    }

    @Published var knownGroups: [GroupInfo] = [] {
        didSet { if !isLoadingSelection { saveKnownGroups() } }
    }

    // NOTE: Marked as internal so the implementation can live in file-split extensions.
    // Treat as implementation detail of MovieStore.
    let cloudStore: CloudKitMovieStore?
    let cloudRatingStore: CloudKitRatingStore?
    let persistence: PersistenceManager
    let defaults: UserDefaults
    let ratingJournal: any RatingMutationJournaling
    let movieDirtyJournal: MovieCloudDirtyJournal
    let ratingTiming: any RatingSyncTiming
    let networkIsAvailable: () -> Bool
    let automaticallyStartCloudSync: Bool
    let automaticallyLoadInitialCloudData: Bool
    let quickAddEnrichmentQueue: MovieQuickAddEnrichmentQueue?
    let quickAddNow: @MainActor () -> Date
    let optionalMetadataService: OptionalMovieMetadataService
    let automaticallyEnrichMovieMetadata: Bool
    let optionalMetadataIsAllowed: @MainActor () -> Bool
    let optionalMetadataSeedSink: @MainActor ([PersonPopularityStore.Seed], Date) -> Void
    var optionalMetadataGenerationID = UUID()
    var optionalMetadataSources: OptionalMovieMetadataSourceState
    let castMetadataEnrichment = OptionalCastMetadataEnrichmentOwner()
    let goalsMetadataEnrichment = OptionalGoalsMetadataEnrichmentOwner()
    let cloudLoader: (any MovieStoreCloudLoading)?
    let cacheRecoveryLoader: (any MovieCacheRecoveryLoading)?
    var cacheRecoverySession: MovieCacheRecoverySession?
    var cacheRecoveryRequestID: UUID?
    var cacheRecoveryContext: MovieRatingWriteContext?
    var ratingSyncCoordinator: RatingCloudSyncCoordinator?
    var restoredRatingGroups = Set<String>()
    // A transient loss must revoke even a delayed card read. Do not publish
    // the dictionaries to the UI or change the store's refresh behaviour.
    let localReadInterrupted = PassthroughSubject<Void, Never>()
    var ratingRestoreErrors: [String: String] = [:] {
        didSet {
            if ratingRestoreErrors[groupKey(currentGroupId)] != nil { localReadInterrupted.send() }
        }
    }
    var ratingDiscoveryError: String?
    var cacheLoadErrors: [String: String] = [:] {
        didSet {
            if cacheLoadErrors[groupKey(currentGroupId)] != nil { localReadInterrupted.send() }
        }
    }
    var ratingOperationErrors: [String: String] = [:]
    var ratingDeliveryContexts: [UUID: MovieRatingWriteContext] = [:]
    @Published var ratingGroupActivationID = UUID()
    var ratingMergeState = MovieRatingRefreshState()
    var moviePresenceMergeState = MoviePresenceRefreshState()

    var ratingWriteContext: MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: currentGroupId, activationID: ratingGroupActivationID)
    }

    // ✅ must be var: we initialize it only after `self` is fully initialized
    var cloudSyncCoordinator: MovieCloudSyncCoordinator?

    var isApplyingCloudUpdate = false

    /// When we mutate embedded `Movie.ratings`, we must NOT enqueue movie CloudKit diffs.
    /// Ratings are synced as separate CloudKit records (MovieRating).
    var isApplyingRatingUpdate = false

    // Combined sync state (fetch + upload). We use a counter to avoid flicker.
    var syncCount: Int = 0
    var isRefreshingFromCloud: Bool = false
    let cloudRefreshCompletion = CloudRefreshCompletion()
    var cloudRefreshRuntimeID = UUID()
    var currentCloudRefreshPass: MovieCloudRefreshPass?
    var lastCloudRefreshPass: MovieCloudRefreshPass?
    /// Automatic read triggers use the app-owned boundary when installed.
    /// Upload/restoration observers remain owned by this store.
    var requestAppRefresh: (@MainActor () -> Void)?
    var performAppRefresh: (@MainActor (MovieRatingWriteContext, Bool) async -> Void)?
    var contextDidActivate: (@MainActor (MovieRatingWriteContext) -> Void)?

    // Throttle gegen zu viele Cloud-Fetches
    var lastRefreshAt: Date?
    let minRefreshInterval: TimeInterval = 8

    // MARK: - Network reconnect handling

    /// Combine subscription that detects offline → online transitions.
    /// We use this to flush debounced/batched CloudKit writes as soon as the device
    /// reconnects, even if the user isn't currently on the main ContentView.
    var networkCancellable: AnyCancellable?
    var lastNetworkConnected: Bool = true

    // MARK: - GroupContext retry handling

    /// When a UUID-like groupId becomes routable (GroupContext persisted), automatically:
    /// - flush pending writes
    /// - refresh from cloud (zone changes)
    var groupContextCancellable: AnyCancellable?
    var lastGroupContextRetryAtByGroup: [String: Date] = [:]
    let minGroupContextRetryInterval: TimeInterval = 2

    init(useCloud: Bool = true, dependencies: MovieStoreDependencies? = nil,
         launchSelection: AppLaunchSelection? = nil) {
        let dependencies = dependencies ?? MovieStoreDependencies()
        self.persistence = dependencies.persistence
        self.defaults = dependencies.defaults
        self.launchSelection = launchSelection
        let initialGroupID: String?
        let initialGroupName: String?
        if let launchSelection {
            // A recorded local choice must win over an older defaults group.
            initialGroupID = launchSelection.current?.groupID
            initialGroupName = launchSelection.current?.groupName
        } else {
            initialGroupID = dependencies.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
            initialGroupName = dependencies.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        }
        self.optionalMetadataSources = OptionalMovieMetadataSourceState(
            defaults: dependencies.defaults, groupId: initialGroupID
        )
        self.ratingJournal = dependencies.ratingJournal
        self.movieDirtyJournal = dependencies.movieJournal ?? MovieCloudDirtyJournal(rootURL: dependencies.persistence.rootURL)
        self.ratingTiming = dependencies.ratingTiming
        self.networkIsAvailable = dependencies.networkIsAvailable
        self.automaticallyStartCloudSync = dependencies.automaticallyStartCloudSync && DataSafetyRuntime.allowsLiveServices
        self.automaticallyLoadInitialCloudData = dependencies.automaticallyLoadInitialCloudData
        self.quickAddEnrichmentQueue = dependencies.quickAddEnrichmentQueue
        self.quickAddNow = dependencies.quickAddNow
        self.optionalMetadataService = dependencies.optionalMetadataService
            ?? (DataSafetyRuntime.allowsLiveServices ? .shared : .disabled)
        self.automaticallyEnrichMovieMetadata = dependencies.automaticallyEnrichMovieMetadata
        self.optionalMetadataIsAllowed = dependencies.optionalMetadataIsAllowed
        self.optionalMetadataSeedSink = dependencies.optionalMetadataSeedSink

        // 1) Initialize all stored properties WITHOUT capturing `self`
        let mayCreateLiveServices = useCloud && DataSafetyRuntime.allowsLiveServices
        let movieCloud = mayCreateLiveServices ? CloudKitMovieStore() : nil
        let ratingCloud = mayCreateLiveServices ? CloudKitRatingStore() : nil
        self.cloudStore = movieCloud
        self.cloudRatingStore = ratingCloud
        let loader: (any MovieStoreCloudLoading)?
        if let injected = dependencies.cloudLoader {
            loader = injected
        } else if let movieCloud {
            loader = LiveMovieStoreCloudLoader(movieStore: movieCloud, ratingStore: ratingCloud, defaults: dependencies.defaults)
        } else { loader = nil }
        self.cloudLoader = loader
        self.cacheRecoveryLoader = dependencies.recoveryLoader ?? (loader as? any MovieCacheRecoveryLoading)
        self.cloudSyncCoordinator = nil

        // 2) Load persisted state
        self.knownGroups = Self.loadKnownGroups(defaults: defaults)

        self.currentGroupId = initialGroupID
        self.currentGroupName = initialGroupName ?? knownGroups.first { $0.id == initialGroupID }?.name
        addOrUpdateCurrentGroupInKnownGroups()
        isLoadingSelection = false

        // Load per-group sync meta (pending, last sync, last error)
        loadSyncMetaForCurrentGroup()

        // 3) Load local caches without triggering persistence/sync noise
        isApplyingCloudUpdate = true
        loadMovieCaches(groupId: currentGroupId)
        isApplyingCloudUpdate = false

        if useCloud && (mayCreateLiveServices || dependencies.ratingTransport != nil) {
            configureRatingSync(transport: dependencies.ratingTransport)
            restoreAllPendingRatings()
        }

        // 4) Now `self` is fully initialized -> safe to capture `self` in closures.
        configureCloudSyncIfNeeded(useCloud: useCloud && automaticallyStartCloudSync)

        // Always listen for reconnects; flush is a no-op if Cloud sync isn't enabled.
        scheduleOptionalCastEnrichment()
        if automaticallyStartCloudSync {
            setupNetworkReconnectHandling()

            // When routing becomes available for a sharing group, retry flush + refresh.
            setupGroupContextRetryHandling()
        }
    }

    // MARK: - Preview

    static func preview() -> MovieStore {
        let resources = DataSafetyResources(component: "movie-preview")
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        ))
        if store.movies.isEmpty {
            store.movies = sampleMovies
        }
        return store
    }
}
