//
//  UserStore.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

import Foundation
import Combine
internal import SwiftUI

@MainActor
class UserStore: ObservableObject {

    // MARK: - Sync status model

    struct SyncStatus: Codable, Equatable {
        var lastSuccessAt: Date?
        var lastAttemptAt: Date?
        var lastErrorMessage: String?
        var lastErrorAt: Date?
    }

    static let syncStatusByGroupKey = GroupScopedStorage.UserDefaultsKey.userStoreSyncStatusByGroup

    // MARK: - Public state

    /// Process-local identity for roster publications and profile changes within one activation.
    private(set) var memberStateRevision: UInt64 = 1

    @Published var users: [User] = [] {
        didSet {
            memberStateRevision &+= 1
            if let groupID = currentGroupId {
                reminderDomainDidChange?(.membersChanged(groupID: groupID))
            }
            #if DEBUG
            if isIsolatedRatingTestStore { return }
            #endif
            if isApplyingCloudUpdate { return }
            persistence.saveUsers(users, groupId: currentGroupId)
        }
    }

    /// Wer gerade bewertet etc.
    @Published var selectedUser: User? {
        didSet {
            if oldValue != selectedUser { memberStateRevision &+= 1 }
            #if DEBUG
            if isIsolatedRatingTestStore { return }
            #endif
            // An empty or incomplete member cache cannot revoke the UUID
            // awaiting an exact match on the next confirmed member read.
            if selectedUser == nil, resolvingLaunchMember {
                notificationIdentity.update(id: nil, name: nil)
                return
            }
            launchSelection?.recordMember(selectedUser?.id, groupID: currentGroupId)
            // Persist per-group selection so the app can restore the active member on next launch.
            SelectedUserSelectionStore.setSelectedUser(
                groupId: currentGroupId,
                userId: selectedUser?.id,
                userName: selectedUser?.name,
                defaults: defaults
            )

            // P2 full: Persist current identity so we can suppress notifications for own actions.
            // (Global "best effort" identity — used by the notification layer.)
            notificationIdentity.update(id: selectedUser?.id, name: selectedUser?.name)
        }
    }

    /// Wird gesetzt, während wir Members aus iCloud laden oder Änderungen pushen.
    @Published var isSyncing: Bool = false

    /// Anzahl lokaler Mitgliederänderungen, die noch auf die Gruppe synchronisiert werden.
    @Published private(set) var pendingCloudChangesCount: Int = 0

    /// Aktualisiert den schreibgeschützten Queue-Zähler aus der Store-internen Sync-Pipeline.
    func updatePendingCloudChangesCount(_ count: Int) {
        pendingCloudChangesCount = max(0, count)
    }

    // MARK: - Sync UX / Trust (subtle status indicators)

    /// Last time we successfully fetched or wrote members to iCloud.
    @Published var lastCloudSyncSuccessAt: Date?

    /// Last time we attempted any member sync.
    @Published var lastCloudSyncAttemptAt: Date?

    /// Human-readable last iCloud sync error (if any).
    @Published var lastCloudSyncErrorMessage: String?

    /// When the last iCloud sync error happened.
    @Published var lastCloudSyncErrorAt: Date?

    // MARK: - Internal state for split responsibilities

    var syncStatusByGroup: [String: SyncStatus] = [:]

    /// Zu welcher Gruppe gehören diese `users`?
    var currentGroupId: String? {
        didSet { if oldValue != currentGroupId { groupActivationID = UUID() } }
    }
    @Published var groupActivationID = UUID()
    let memberReadContextChanged = PassthroughSubject<Void, Never>()
    var activeRefreshContext: MovieRatingWriteContext? {
        didSet { if oldValue != activeRefreshContext { memberReadContextChanged.send() } }
    }
    /// One personal observer; local cache publications are not membership proofs.
    var reminderDomainDidChange: (@MainActor (MovieNightReminderDomainEvidence) -> Void)?
    let contextProvider: (() -> MovieRatingWriteContext)?
    var refreshSessionID = UUID()
    var memberRefreshReceipt: MemberRefreshReceipt?
    let injectedMemberReader: (any MemberCloudReading)?
    /// The app supplies its one refresh owner. Outbox observers still flush locally.
    var requestAppRefresh: (() -> Void)?
    var performAppRefresh: (@MainActor (MovieRatingWriteContext, Bool) async -> Void)?

    /// CloudKit-Backend (Members).
    lazy var cloudStore = CloudKitUserStore()
    let useCloud: Bool
    let persistence: PersistenceManager
    let defaults: UserDefaults
    let notificationIdentity: any UserStoreNotificationIdentity
    let launchSelection: AppLaunchSelection?
    var resolvingLaunchMember = false
    private let isolatedResources: DataSafetyResources?

    /// Lokale, gruppenspezifische Ablage der komprimierten Profilbilder.
    let avatarStorage: MemberAvatarStorage

    /// Persistente Outbox für Member- und Avatar-Änderungen.
    var memberCloudSyncCoordinator: UserCloudSyncCoordinator!

    /// Verhindert didSet-Schleifen beim Cloud-Apply.
    var isApplyingCloudUpdate: Bool = false

    /// Throttle gegen „zu viele“ Fetches (z.B. App wird aktiv + Pull-to-refresh kurz hintereinander).
    var lastRefreshAt: Date?
    let minRefreshInterval: TimeInterval = 8
    var isRefreshingFromCloud = false
    let cloudRefreshCompletion = CloudRefreshCompletion()

    /// Referenzzählung verhindert, dass paralleler Pull-to-Refresh und Outbox-Flush den Status verfälschen.
    var activeCloudSyncOperationCount = 0

    var networkCancellable: AnyCancellable?
    var groupContextCancellable: AnyCancellable?
    var lastNetworkConnected = true

    // MARK: - Init

    #if DEBUG
    private var isIsolatedRatingTestStore = false

    /// Used exclusively by the offline rating-draft UI fixture. No cloud coordinator,
    /// retry observer, member fetch or persisted profile selection is started here.
    convenience init(testUsers: [User], selectedUser: User?) {
        let resources = DataSafetyResources(component: "rating-users")
        self.init(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        isIsolatedRatingTestStore = true
        currentGroupId = nil
        users = testUsers
        self.selectedUser = selectedUser
    }
    #endif

    init(
        useCloud: Bool = true, persistence: PersistenceManager? = nil, defaults: UserDefaults? = nil,
        automaticallyLoadInitialCloudData: Bool = true,
        memberReader: (any MemberCloudReading)? = nil,
        launchSelection: AppLaunchSelection? = nil,
        notificationIdentity: (any UserStoreNotificationIdentity)? = nil,
        contextProvider: (() -> MovieRatingWriteContext)? = nil
    ) {
        let needsFallback = persistence == nil || defaults == nil
        let resources = DataSafetyRuntime.requiresIsolation && needsFallback ? DataSafetyResources(component: "members") : nil
        isolatedResources = resources
        self.persistence = persistence ?? resources?.persistence ?? .shared
        let resolvedDefaults = defaults ?? resources?.defaults ?? DataSafetyRuntime.defaults
        self.defaults = resolvedDefaults
        self.notificationIdentity = notificationIdentity ?? DefaultsNotificationIdentity(defaults: resolvedDefaults)
        self.avatarStorage = MemberAvatarStorage(rootURL: self.persistence.rootURL)
        self.useCloud = useCloud && DataSafetyRuntime.allowsLiveServices
        self.injectedMemberReader = memberReader
        self.launchSelection = launchSelection
        self.contextProvider = contextProvider
        // Per-group sync status (so Settings show the right group)
        syncStatusByGroup = Self.loadSyncStatusByGroup(defaults: self.defaults)

        let initialGroupID: String?
        if let launchSelection {
            initialGroupID = launchSelection.current?.groupID
        } else {
            initialGroupID = self.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        }
        currentGroupId = initialGroupID

        // Ensure published status matches the current group immediately.
        applySyncStatusForCurrentGroup()

        isApplyingCloudUpdate = true
        users = self.persistence.loadUsers(groupId: initialGroupID)
        isApplyingCloudUpdate = false
        restoreSelection(forGroupId: initialGroupID)

        guard self.useCloud else { return }
        configureMemberCloudSync()
        restorePendingMemberCloudWrites(forGroupId: initialGroupID)
        setupMemberCloudRetryHandling()

        // Falls wir direkt in einer Gruppe sind: Members aus iCloud nachladen.
        if automaticallyLoadInitialCloudData, let gid = initialGroupID, !gid.isEmpty {
            Task { await self.refreshFromCloud(force: true) }
        }
    }

    static func preview() -> UserStore {
        let resources = DataSafetyResources(component: "member-preview")
        return UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
    }
}
