import Combine
import Foundation
internal import UIKit

/// One environment-owned observer/queue for every window, on the existing stores.
@MainActor
final class MovieNightReminderProcessOwner: ObservableObject {
    let reconciler: MovieNightReminderReconciler
    @Published var sourceIssue: String?
    let preferences: MovieNightReminderPreferenceStore
    let openingReceipts: MovieNightReminderReceiptStore
    let ledger: MovieNightReminderSourceLedger
    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let groups: CloudKitGroupStore
    let now: @MainActor () -> Date
    let allowsRuntime: @MainActor () -> Bool
    var discovery: GroupDiscoveryResult
    var nightBasis: MovieNightReminderNightBasis?
    var memberBasis: MovieNightReminderMemberBasis?
    var failedNightGroups: Set<String> = []
    var failedMemberGroups: Set<String> = []
    var failedGroups: Set<String> { failedNightGroups.union(failedMemberGroups) }
    var terminalSources: [MovieNightReminderKey: MovieNightReminderSource] = [:]
    var accountSuspensionNeedsWrite = false
    var didCheckInitialReminderCache = false
    var observations: [AnyCancellable] = []
    private var notificationObservers: [NSObjectProtocol] = []

    init(movies: MovieStore, users: UserStore, nights: MovieNightStore, groups: CloudKitGroupStore,
         preferences: MovieNightReminderPreferenceStore, ledger: MovieNightReminderSourceLedger,
         client: any MovieNightNotificationClient, permissions: NotificationsPermissionManager,
         openingReceipts: MovieNightReminderReceiptStore? = nil,
         now: @escaping @MainActor () -> Date = Date.init,
         allowsRuntime: @escaping @MainActor () -> Bool = { DataSafetyRuntime.allowsLiveServices },
         observesSystem: Bool = true) {
        self.movies = movies; self.users = users; self.nights = nights; self.groups = groups
        self.preferences = preferences; self.ledger = ledger; self.now = now
        let receipts = openingReceipts ?? MovieNightReminderReceiptStore(
            persistence: MovieNightReminderMemoryPersistence())
        self.openingReceipts = receipts
        self.allowsRuntime = allowsRuntime
        discovery = groups.discovery
        reconciler = MovieNightReminderReconciler(client: client, now: now,
            didAccept: { try receipts.record($0) })
        nights.reminderDomainDidChange = { [weak self] evidence in self?.receive(evidence) }
        users.reminderDomainDidChange = { [weak self] evidence in self?.receive(evidence) }
        groups.reminderAccessDidEnd = { [weak self] group in self?.endAccess(groupID: group) }
        preferences.preferenceDidChange = { [weak self] in
            self?.checkpointCurrentSources()
            self?.requestReconcile()
        }
        observations.append(groups.$discovery.dropFirst().sink { [weak self] value in
            self?.receiveDiscovery(value)
        })
        observations.append(movies.$ratingGroupActivationID.removeDuplicates().dropFirst().sink { [weak self] _ in
            guard let self else { return }
            self.nightBasis = nil; self.memberBasis = nil
            self.requestReconcile()
        })
        // Profile changes revoke PR-2 UI leases, but do not transfer/delete any
        // other profile's explicit personal choice or scheduling checkpoint.
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.requestReconcile()
        })
        observations.append(permissions.$state.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.requestReconcile()
        })
        if observesSystem { installSystemObservers() }
        requestReconcile()
    }

    func requestReconcile() {
        let allowed = allowsRuntime()
        reconciler.request(prepare: { [weak self] foreignCount in
            guard let self else { return nil }
            do {
                let plan = try self.prepare(nonOwnedPendingCount: foreignCount)
                if plan != nil, self.failedGroups.isEmpty { self.sourceIssue = nil }
                return plan
            } catch {
                self.sourceIssue = error.localizedDescription
                throw error
            }
        }, allowsScheduling: allowed)
    }

    /// Called synchronously before central refresh invalidates its account run.
    /// Wishes survive; each key needs matching fresh domain/access proof again.
    func accountDidChange() {
        nightBasis = nil; memberBasis = nil
        accountSuspensionNeedsWrite = true
        do {
            try ledger.suspendForAccountChange()
            accountSuspensionNeedsWrite = false
        } catch { sourceIssue = error.localizedDescription }
        reconciler.request(prepare: { [weak self] count in
            guard let self else { return nil }
            return try self.prepare(nonOwnedPendingCount: count)
        }, allowsScheduling: false)
    }

    private func installSystemObservers() {
        for name in [UIApplication.didBecomeActiveNotification, UIApplication.significantTimeChangeNotification,
                     NSNotification.Name.NSSystemTimeZoneDidChange] {
            notificationObservers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
                [weak self] _ in MainActor.assumeIsolated { self?.requestReconcile() }
            })
        }
    }
}

@MainActor
struct MovieNightReminderNightBasis {
    let groupID: String
    let context: MovieRatingWriteContext?
    let activationID: UUID
    let sessionID: UUID
    var confirmedEventIDs: Set<UUID>?
    let runtimeID: UUID
    let routingRevision: UUID
}

@MainActor
struct MovieNightReminderMemberBasis {
    let groupID: String
    let context: MovieRatingWriteContext?
    let activationID: UUID
    let sessionID: UUID
    var memberIDs: Set<UUID>
    var memberNames: [UUID: String]
    let runtimeID: UUID
    let routingRevision: UUID
}
