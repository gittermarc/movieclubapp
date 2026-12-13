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

    @Published var eventsByGroup: [String: [MovieNightEvent]] = [:] {
        didSet {
            if isLoaded {
                let changed = Set(oldValue.keys).union(eventsByGroup.keys)
                    .filter { oldValue[$0] != eventsByGroup[$0] }
                if !changed.isEmpty { reminderDomainDidChange?(.nightGroupsChanged(groupIDs: Set(changed))) }
            }
            reminderDomainDidChange?(.nightChanged)
        }
    }
    @Published var responsesByGroup: [String: [MovieNightResponse]] = [:] {
        didSet {
            if isLoaded {
                let changed = Set(oldValue.keys).union(responsesByGroup.keys)
                    .filter { oldValue[$0] != responsesByGroup[$0] }
                if !changed.isEmpty { reminderDomainDidChange?(.nightGroupsChanged(groupIDs: Set(changed))) }
            }
            reminderDomainDidChange?(.nightChanged)
        }
    }
    @Published var activityByGroup: [String: [MovieNightActivityEvent]] = [:]
    @Published var presetsByGroup: [String: [MovieRoulettePreset]] = [:]
    @Published var isLoaded: Bool = false {
        didSet { reminderDomainDidChange?(.nightChanged) }
    }
    @Published var localPersistenceError: String? {
        didSet { reminderDomainDidChange?(.nightChanged) }
    }
    /// One process-owned personal observer. It never owns or triggers a read.
    var reminderDomainDidChange: (@MainActor (MovieNightReminderDomainEvidence) -> Void)?
    @Published var completionIssuesByEvent: [UUID: String] = [:]
    var completionPermits: [UUID: MovieNightCompletionPermit] = [:]
    var personalCalendarLeases: [MovieNightCalendarWeakLease] = []
    var personalReminderLeases: [MovieNightReminderWeakLease] = []
    @Published var planningIssuesByEvent: [MovieNightEventQueueKey: String] = [:]
    var planningRecords: [MovieNightPlanningRecord] = []
    var planningBusy: Set<MovieNightEventQueueKey> = []
    var planningPermits: [MovieNightEventQueueKey: MovieNightCompletionPermit] = [:]
    var planningIsBlocked: ((String, UUID) throws -> Bool)?
    /// The completion workflow alone; finalization recovery must not reject its
    /// own accepted claim through the broader planning admission wrapper.
    var filmFinalizationIsBlocked: ((String, UUID) throws -> Bool)?

    @Published var pollsByGroup: [String: [MovieNightPoll]] = [:]
    @Published var pollBallotsByGroup: [String: [MovieNightPollBallot]] = [:]
    @Published var pollIssuesByGroup: [String: String] = [:]
    @Published var pollCloudReadByGroup: [String: DomainRefreshResult] = [:]
    @Published var eventCloudReadByGroup: [String: DomainRefreshResult] = [:]
    @Published var pollRecords: [MovieNightPollRecord] = []
    var pollBackfillVersions: [String: Int] = [:]
    var pollStoredIssues: [MovieNightPollStoredIssue] = []
    var pollCloudOpaqueRecords: [MovieNightPollCloudOpaqueRecord] = []
    var pollRemovedKeys: Set<String> = []
    var pollBallotRemovedKeys: Set<String> = []
    var pollBusy: Set<String> = []
    var pollPermits: [String: MovieNightCompletionPermit] = [:]
    /// In-flight film writes share event admission with the explicit completion
    /// workflow; independent member ballots still retain independent queue keys.
    var filmPollWrites: [UUID: MovieNightEventQueueKey] = [:]
    @Published var pollFinalizations: [MovieNightPollFinalizationRecord] = []
    var pollFinalizationCloud: (any MovieNightPollFinalizationCloudWriting)?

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
        beforeInitialLoad: (@MainActor () async -> Void)? = nil,
        contextProvider: (() -> MovieRatingWriteContext)? = nil,
        cloudWriter: (any MovieNightCloudWriting)? = nil,
        dirtyJournal: MovieNightCloudDirtyJournal? = nil,
        networkIsAvailable: (() -> Bool)? = nil,
        finalizationCloud: (any MovieNightPollFinalizationCloudWriting)? = nil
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
            do {
                if let beforeInitialLoad {
                    await beforeInitialLoad()
                    guard !Task.isCancelled else { return }
                }
                let snapshot = try await self.persistence.loadConfirmed()
                guard !Task.isCancelled else { return }
                self.eventsByGroup = snapshot.eventsByGroup
                self.responsesByGroup = snapshot.responsesByGroup
                self.activityByGroup = snapshot.activityByGroup
                self.presetsByGroup = snapshot.presetsByGroup
                self.planningRecords = snapshot.planningRecords
                self.adoptPollSnapshot(snapshot)
                for event in snapshot.eventsByGroup.values.flatMap({ $0 }) {
                    if let issue = event.completionIssue { self.completionIssuesByEvent[event.id] = issue }
                }
                self.localPersistenceError = nil
                self.isLoaded = true
                self.restoreCompletionSeeds(snapshot)
                self.restorePlanningSeeds(snapshot)
                self.restorePollSeeds(snapshot)
            } catch {
                guard !Task.isCancelled else { return }
                self.localPersistenceError = error.localizedDescription
                // An unsuccessful read is not a successfully loaded empty stock.
            }
        }

        let writer: (any MovieNightCloudWriting)?
        if let cloudWriter { writer = cloudWriter }
        else { writer = self.cloudStore }
        self.pollFinalizationCloud = finalizationCloud ?? (writer as? any MovieNightPollFinalizationCloudWriting)
        if let writer {
            self.cloudSyncCoordinator = MovieNightCloudSyncCoordinator(
                cloudStore: writer,
                beginSync: { [weak self] in self?.beginSync() },
                endSync: { [weak self] in self?.endSync() },
                networkIsAvailable: networkIsAvailable ?? { DataSafetyRuntime.allowsLiveServices && NetworkMonitor.shared.isConnected },
                pendingCountDidChange: { [weak self] count, groupId in
                    self?.applyPendingCount(count, forGroupId: groupId)
                },
                batchDidSucceed: { [weak self] groupId in
                    self?.markCloudSyncSuccess(forGroupId: groupId)
                },
                batchDidFail: { [weak self] error, groupId in
                    self?.markCloudSyncFailure(error, forGroupId: groupId)
                },
                dirtyJournal: dirtyJournal,
                eventDidSync: { [weak self] event in self?.acknowledgeCompletion(event) },
                planningDidSync: { [weak self] ids in self?.acknowledgePlanning(ids) },
                pollDidSync: { [weak self] group, ids in self?.acknowledgePolls(groupID: group, operationIDs: ids) }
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
        invalidatePersonalCalendarLeases()
        invalidatePersonalReminderLeases()
        for permit in completionPermits.values { permit.invalidate() }
        for permit in planningPermits.values { permit.invalidate() }
        for permit in pollPermits.values { permit.invalidate() }
        completionPermits.removeAll()
        activeContext = context
        activationRevision = UUID()
    }

    func invalidateRefreshSession() {
        reminderDomainDidChange?(.nightSourceInvalidated)
        invalidatePersonalCalendarLeases()
        invalidatePersonalReminderLeases()
        for permit in planningPermits.values { permit.invalidate() }
        for permit in pollPermits.values { permit.invalidate() }
        // Account notifications use this existing invalidation boundary.
        // A fresh account namespace requires its own successful one-time read.
        defaults.set(UUID().uuidString, forKey: MovieNightPollBackfill.accountNamespaceKey)
        refreshSessionID = UUID()
        refreshReceipt = nil
        lastRefreshAtByGroup.removeAll()
    }
}
