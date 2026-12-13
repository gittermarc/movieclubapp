//
//  CloudKitGroupStore.swift
//  filmfreaks
//
//  Creates and lists CloudKit-sharing based groups.
//

import Foundation
import CloudKit
import Combine
internal import SwiftUI

@MainActor
final class CloudKitGroupStore: ObservableObject {

    // MARK: - Published

    @Published var ownedGroups: [GroupContext] = []
    @Published var sharedGroups: [GroupContext] = []
    @Published var discovery: GroupDiscoveryResult

    // MARK: - Dependencies

    private let providedContainer: CKContainer?
    private let providedReader: (any GroupDiscoveryReading)?
    let defaults: UserDefaults
    let notifications: NotificationCenter
    var discoveryRequestID = UUID()
    var discoveryRuntimeID = UUID()
    var discoveryObservers: [NSObjectProtocol] = []
    var requestAppRefresh: (@MainActor () -> Void)?
    var refreshAfterMutation: (@MainActor () async -> GroupDiscoveryResult?)?
    /// Confirmed successful delete/leave, distinct from routing-cache changes.
    var reminderAccessDidEnd: (@MainActor (String) -> Void)?
    var launchSelectionAccessDidEnd: (@MainActor (String) -> Void)?
    var hasLiveDiscoveryReader: Bool { providedReader == nil && DataSafetyRuntime.allowsLiveServices }
    lazy var container: CKContainer = providedContainer ?? .default()
    lazy var discoveryReader: any GroupDiscoveryReading = providedReader ?? CloudKitGroupDiscoveryReader { [unowned self] in self.container }
    var privateDB: CKDatabase { container.privateCloudDatabase }
    var sharedDB: CKDatabase { container.sharedCloudDatabase }

    lazy var subscriptionManager = CloudKitActivitySubscriptionManager(container: container)

    // MARK: - CloudKit schema

    static let groupRecordType = "FFGroup"
    static let nameKey = "name"
    static let createdAtKey = "createdAt"

    private var lastICloudProblemToastAt: Date?

    init(container: CKContainer? = nil, reader: (any GroupDiscoveryReading)? = nil,
         defaults: UserDefaults = DataSafetyRuntime.defaults, notificationCenter: NotificationCenter = .default) {
        self.providedContainer = container
        self.providedReader = reader
        self.defaults = defaults
        self.notifications = notificationCenter
        discovery = GroupDiscoveryResult(ticket: GroupDiscoveryTicket(requestID: UUID(),
            runtimeID: UUID(), contextRevision: GroupContextStore.revision(defaults: defaults)))
        discovery = initialDiscovery(ticket: discoveryTicket)
        updateDisplayedGroups()

        discoveryObservers.append(notificationCenter.addObserver(forName: .CKAccountChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.invalidateDiscoverySession() }
        })
        for name in [Notification.Name.groupContextDidRemove, .groupContextDidUpsert] {
            discoveryObservers.append(notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.discovery.ticket.contextRevision != GroupContextStore.revision(defaults: self.defaults) else { return }
                    self.invalidateDiscoveryMetadata()
                }
            })
        }

        guard hasLiveDiscoveryReader else { return }

        // When a share is accepted, refresh the list.
        discoveryObservers.append(notificationCenter.addObserver(
            forName: .cloudKitShareAccepted,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if let requestAppRefresh = self.requestAppRefresh { requestAppRefresh() }
                else { _ = await self.refresh() }
            }
        })
    }

    // MARK: - Public API

    func createGroup(name: String) async throws -> GroupContext {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let ticket = discoveryTicket
        let ctx = try await createGroupRecord(name: trimmed, ticket: ticket)
        GroupContextStore.upsert(ctx, defaults: defaults, notificationCenter: notifications)

        let result = await refreshFollowingMutation()
        try requireCurrentGroupAccess(result.ticket)
        guard result.isCurrent, result.ticket.runtimeID == ticket.runtimeID else {
            throw GroupDiscoveryFailure(kind: .superseded, message: "Der iCloud-Kontext hat sich während des Erstellens geändert.")
        }
        return ctx
    }

    // MARK: - Delete / Leave

    /// Deletes an Owned group (the current user is the owner).
    /// This removes the entire record zone in the private database (including all movies/ratings/goals/members).
    func deleteOwnedGroup(_ group: GroupContext) async throws {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        guard group.scope == .private else {
            throw NSError(
                domain: "CloudKitGroupStore",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Nur Owned-Gruppen können gelöscht werden."]
            )
        }
        let admission = try await verifyAccessibleGroupForAction(group)
        try requireCurrentGroupAccess(admission.ticket)
        let zoneID = CKRecordZone.ID(zoneName: admission.context.zoneName, ownerName: admission.context.ownerName)

        do {
            try await deleteRecordZone(in: privateDB, zoneID: zoneID)
        } catch {
            try requireCurrentGroupAccess(admission.ticket)
            if let ck = error as? CKError, ck.code == .zoneNotFound {
                // Already gone -> treat as success.
            } else {
                throw error
            }
        }

        try requireCurrentGroupAccess(admission.ticket)
        launchSelectionAccessDidEnd?(group.id)
        reminderAccessDidEnd?(group.id)
        GroupContextStore.remove(groupId: group.id, defaults: defaults, notificationCenter: notifications)
        let result = await refreshFollowingMutation()
        try requireCurrentGroupAccess(result.ticket)
        guard result.isCurrent, result.ticket.runtimeID == admission.ticket.runtimeID else {
            throw GroupDiscoveryFailure(kind: .superseded, message: "Der iCloud-Kontext hat sich während des Löschens geändert.")
        }
    }

    /// Leaves a Shared group (removes it from the user's shared database).
    func leaveSharedGroup(_ group: GroupContext) async throws {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        guard group.scope == .shared else {
            throw NSError(
                domain: "CloudKitGroupStore",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "Nur Shared-Gruppen können verlassen werden."]
            )
        }
        let admission = try await verifyAccessibleGroupForAction(group)
        try requireCurrentGroupAccess(admission.ticket)
        let zoneID = CKRecordZone.ID(zoneName: admission.context.zoneName, ownerName: admission.context.ownerName)

        do {
            try await deleteRecordZone(in: sharedDB, zoneID: zoneID)
        } catch {
            try requireCurrentGroupAccess(admission.ticket)
            if let ck = error as? CKError, ck.code == .zoneNotFound {
                // Already gone -> treat as success.
            } else {
                throw error
            }
        }

        try requireCurrentGroupAccess(admission.ticket)
        launchSelectionAccessDidEnd?(group.id)
        reminderAccessDidEnd?(group.id)
        GroupContextStore.remove(groupId: group.id, defaults: defaults, notificationCenter: notifications)
        let result = await refreshFollowingMutation()
        try requireCurrentGroupAccess(result.ticket)
        guard result.isCurrent, result.ticket.runtimeID == admission.ticket.runtimeID else {
            throw GroupDiscoveryFailure(kind: .superseded, message: "Der iCloud-Kontext hat sich während des Verlassens geändert.")
        }
    }

    // MARK: - Account / UX

    func fetchAccountStatus() async throws -> CKAccountStatus {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        return try await withCheckedThrowingContinuation { cont in
            container.accountStatus { status, error in
                if let error {
                    cont.resume(throwing: error)
                } else {
                    cont.resume(returning: status)
                }
            }
        }
    }

    func maybeShowICloudProblemToast(status: CKAccountStatus) {
        let now = Date()
        if let last = lastICloudProblemToastAt, now.timeIntervalSince(last) < 120 {
            return
        }
        lastICloudProblemToastAt = now

        let message: String
        switch status {
        case .noAccount:
            message = "Du bist nicht bei iCloud angemeldet. Bitte iCloud in den iOS-Einstellungen aktivieren – sonst funktionieren Cloud-Gruppen & Einladungen nicht."
        case .restricted:
            message = "iCloud ist auf diesem Gerät eingeschränkt (z. B. MDM/Bildschirmzeit). Cloud-Gruppen sind daher nicht verfügbar."
        default:
            message = "iCloud ist gerade nicht verfügbar."
        }

        ToastCenter.shared.show(
            .error(title: "iCloud erforderlich", message: message),
            autoHideAfter: 4.0
        )
    }
}
