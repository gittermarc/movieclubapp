//
//  MovieNightStore.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
internal import SwiftUI
import Combine

/// Group-scoped store for movie night proposals and responses.
///
/// P0: Local-only persistence (JSON) via `MovieNightLocalPersistence`.
/// P2: Adds local activity events + accept/decline flow.
@MainActor
final class MovieNightStore: ObservableObject {

    // MARK: - Published state

    @Published var eventsByGroup: [String: [MovieNightEvent]] = [:]
    @Published var responsesByGroup: [String: [MovieNightResponse]] = [:]
    @Published var activityByGroup: [String: [MovieNightActivityEvent]] = [:]
    @Published var presetsByGroup: [String: [MovieRoulettePreset]] = [:]
    @Published var isLoaded: Bool = false

    // MARK: - Sync transparency (per group)

    /// Combined sync state (fetch + upload). We use a counter to avoid flicker.
    @Published var isSyncing: Bool = false

    /// Number of locally queued changes that still need to be pushed to iCloud (per group).
    @Published var pendingCloudChangesByGroup: [String: Int] = [:]

    /// Timestamp of the last successful sync (fetch or upload) per group.
    @Published var lastCloudSyncAtByGroup: [String: Date] = [:]

    /// Last sync error message (best effort) per group. Cleared on success.
    @Published var lastCloudSyncErrorByGroup: [String: String] = [:]

    // MARK: - Cloud

    let useCloud: Bool
    let cloudStore: CloudKitMovieNightStore?
    let injectedCloudReader: (any MovieNightCloudReading)?
    let contextProvider: (() -> MovieRatingWriteContext)?
    private(set) var activeContext: MovieRatingWriteContext?
    var activationRevision = UUID()
    var refreshSessionID = UUID()
    var refreshReceipt: MovieNightRefreshReceipt?
    var requestAppRefresh: (() -> Void)?
    var performAppRefresh: (@MainActor (MovieRatingWriteContext, Bool) async -> Void)?

    var isRefreshingFromCloud: Bool = false
    let cloudRefreshCompletion = CloudRefreshCompletion()
    var lastRefreshAtByGroup: [String: Date] = [:]
    let minRefreshInterval: TimeInterval = 8

    var cloudSyncCoordinator: MovieNightCloudSyncCoordinator?

    // Combined sync state (fetch + upload). We use a counter to avoid flicker.
    var syncCount: Int = 0

    // MARK: - Network reconnect handling

    var networkCancellable: AnyCancellable?
    var lastNetworkConnected: Bool = true

    // MARK: - GroupContext retry handling

    /// When a Sharing/Zone group becomes routable (GroupContext persisted), automatically:
    /// - flush pending writes
    /// - refresh from cloud
    var groupContextCancellable: AnyCancellable?
    var lastGroupContextRetryAtByGroup: [String: Date] = [:]
    let minGroupContextRetryInterval: TimeInterval = 2

    var initialLoadTask: Task<Void, Never>?
    var persistenceTask: Task<Void, Never>?

    let persistence: MovieNightLocalPersistence
    let defaults: UserDefaults
    private let isolatedResources: DataSafetyResources?

    init(
        useCloud: Bool = true, cloudStore: CloudKitMovieNightStore? = nil,
        persistence: MovieNightLocalPersistence? = nil, defaults: UserDefaults? = nil,
        cloudReader: (any MovieNightCloudReading)? = nil,
        contextProvider: (() -> MovieRatingWriteContext)? = nil
    ) {
        let needsFallback = persistence == nil || defaults == nil
        let resources = DataSafetyRuntime.requiresIsolation && needsFallback ? DataSafetyResources(component: "movie-nights") : nil
        isolatedResources = resources
        self.persistence = persistence ?? MovieNightLocalPersistence(baseDirectory: resources?.rootURL)
        self.defaults = defaults ?? resources?.defaults ?? DataSafetyRuntime.defaults
        self.useCloud = useCloud && DataSafetyRuntime.allowsLiveServices
        self.injectedCloudReader = cloudReader
        self.contextProvider = contextProvider

        if self.useCloud {
            // Avoid constructing a MainActor-isolated CloudKit store as a default argument.
            // Default arguments are evaluated in the caller's context, which can be nonisolated.
            let resolved = cloudStore ?? CloudKitMovieNightStore()
            self.cloudStore = resolved
        } else {
            self.cloudStore = nil
        }

        self.initialLoadTask = Task { @MainActor in
            let snapshot = await self.persistence.load()
            guard !Task.isCancelled else { return }
            self.eventsByGroup = snapshot.eventsByGroup
            self.responsesByGroup = snapshot.responsesByGroup
            self.activityByGroup = snapshot.activityByGroup
            self.presetsByGroup = snapshot.presetsByGroup
            self.isLoaded = true
        }

        if self.useCloud, let cloudStore = self.cloudStore {
            self.cloudSyncCoordinator = MovieNightCloudSyncCoordinator(
                cloudStore: cloudStore,
                beginSync: { [weak self] in self?.beginSync() },
                endSync: { [weak self] in self?.endSync() },
                networkIsAvailable: { NetworkMonitor.shared.isConnected },
                pendingCountDidChange: { [weak self] count, groupId in
                    self?.applyPendingCount(count, forGroupId: groupId)
                },
                batchDidSucceed: { [weak self] groupId in
                    self?.markCloudSyncSuccess(forGroupId: groupId)
                },
                batchDidFail: { [weak self] error, groupId in
                    self?.markCloudSyncFailure(error, forGroupId: groupId)
                }
            )
            self.cloudSyncCoordinator?.restorePendingChangesFromJournal()
        }

        if self.useCloud {
            setupNetworkReconnectHandling()
            setupGroupContextRetryHandling()
        }
    }

    static func preview() -> MovieNightStore {
        let resources = DataSafetyResources(component: "movie-night-preview")
        return MovieNightStore(useCloud: false,
                              persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
                              defaults: resources.defaults)
    }

    func activate(context: MovieRatingWriteContext) {
        guard contextProvider.map({ $0() == context }) ?? true else { return }
        guard activeContext != context else { return }
        activeContext = context
        activationRevision = UUID()
    }

    func invalidateRefreshSession() {
        refreshSessionID = UUID()
        refreshReceipt = nil
        lastRefreshAtByGroup.removeAll()
    }
}
