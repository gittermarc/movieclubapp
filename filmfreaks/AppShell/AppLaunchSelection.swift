import Foundation
import os

/// One local launch preference, shared by both stores. It conveys no CloudKit
/// access, membership, refresh receipt or authority to open a deep link.
@MainActor
final class AppLaunchSelection {
    nonisolated struct Snapshot: Codable, Equatable, Sendable {
        nonisolated enum Target: Codable, Equatable, Sendable {
            case local
            case group(id: String, name: String?)
        }

        var target: Target
        var memberID: UUID?

        var groupID: String? {
            if case let .group(id, _) = target { return id }
            return nil
        }

        var groupName: String? {
            if case let .group(_, name) = target { return name }
            return nil
        }
    }

    private let persistence: PersistenceManager
    private let defaults: UserDefaults
    private let reportFailure: @MainActor () -> Void
    private let log = Logger(subsystem: "filmfreaks", category: "LaunchSelection")
    private var confirmed: Snapshot?
    private var readFailed = false
    private(set) var current: Snapshot?
    private(set) var hasWriteFailure = false
    var hasCompletedQuickStart: Bool { current != nil }

    init(persistence: PersistenceManager, defaults: UserDefaults,
         reportFailure: @escaping @MainActor () -> Void = {}) {
        self.persistence = persistence
        self.defaults = defaults
        self.reportFailure = reportFailure
        do {
            if let stored = try persistence.loadLaunchSelection() {
                if let id = stored.groupID, CloudKitRouting.normalizedGroupId(id) != id {
                    throw CocoaError(.fileReadCorruptFile)
                }
                confirmed = stored
                current = stored
                if defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) != stored.groupID {
                    log.notice("Startauswahl aus Datei geladen. Die Gruppeneinstellung fehlt oder weicht ab.")
                }
                return
            }
        } catch {
            // Never replace an unreadable original with an inferred default.
            readFailed = true
            log.error("Startauswahl nicht lesbar. Bitte die Gruppe erneut auswählen.")
            reportFailure()
            return
        }

        // Upgrade only a real previous selection. KnownGroups and discovered
        // zones have no ordering that identifies the last active group.
        if let id = CloudKitRouting.normalizedGroupId(
            defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        ) {
            let name = defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
                ?? MovieStore.loadKnownGroups(defaults: defaults).first { $0.id == id }?.name
            let selectedID = SelectedUserSelectionStore.selectedUserId(groupId: id, defaults: defaults)
            // Preserve legacy UUID migration only for a locally matching member.
            // Never infer an identity from a name, list position or notification.
            let legacyID = CurrentUserIdentityStore.currentUserId(defaults: defaults)
            let member = selectedID ?? legacyID.flatMap { candidate in
                persistence.loadUsers(groupId: id).contains { $0.id == candidate } ? candidate : nil
            }
            current = Snapshot(target: .group(id: id, name: name), memberID: member)
            persistIfNeeded()
        } else if OnboardingProgress.getHasSeenQuickStart(defaults: defaults),
                  let id = SelectedUserSelectionStore.selectedUserId(groupId: nil, defaults: defaults) {
            finishQuickStartLocally(memberID: id)
        }
    }

    func finishQuickStartLocally(memberID: UUID?) {
        guard current == nil, !readFailed else { return }
        current = Snapshot(target: .local, memberID: memberID)
        persistIfNeeded()
    }

    // The following discovery refresh can suspend. Prevent relaunch into a
    // departed group without switching any visible store ahead of its handoff.
    func endAccess(groupID: String) {
        guard current?.groupID == groupID else { return }
        select(groupID: nil, name: nil)
    }

    func select(groupID: String?, name: String?) {
        let id = CloudKitRouting.normalizedGroupId(groupID)
        let member: UUID?
        if let current, current.groupID == id {
            member = current.memberID
        } else {
            member = SelectedUserSelectionStore.selectedUserId(groupId: id, defaults: defaults)
        }
        let target: Snapshot.Target = id.map { .group(id: $0, name: name) } ?? .local
        current = Snapshot(target: target, memberID: member)
        persistIfNeeded()
    }

    func rename(groupID: String?, name: String?) {
        guard let id = groupID, current?.groupID == id else { return }
        current?.target = .group(id: id, name: name)
        persistIfNeeded()
    }

    func recordMember(_ id: UUID?, groupID: String?) {
        guard let snapshot = current, snapshot.groupID == groupID else { return }
        current?.memberID = id
        persistIfNeeded()
    }

    func persistIfNeeded() {
        guard let current, hasWriteFailure || confirmed != current else { return }
        do {
            try persistence.saveLaunchSelection(current)
            confirmed = current
            hasWriteFailure = false
        } catch {
            log.error("Startauswahl konnte nicht dauerhaft gespeichert werden.")
            if !hasWriteFailure { reportFailure() }
            hasWriteFailure = true
        }
    }
}
