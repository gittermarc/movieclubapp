#if DEBUG
import Foundation

/// Only the measured process checks what the preparation process left in
/// its own suite. The startup file and registered fallback values cannot
/// stand in for missing settings.
@MainActor
struct PerformanceDefaultsCheck {
    nonisolated enum Failure: LocalizedError, Equatable {
        case session, selection

        var errorDescription: String? {
            switch self {
            case .session:
                return "Messung abgebrochen. Die isolierten UserDefaults der Sitzung fehlen nach dem Neustart."
            case .selection:
                return "Messung abgebrochen. Gruppe, Profil oder Startstatus der Testsuite sind unvollständig."
            }
        }
    }

    static let marker = "AppShellUITest_PerformanceSession_v1"
    private static let onboarding = "Onboarding_HasSeenQuickStart"
    private static let prepared = "AppShellUITest_PreparedDefaults"
    private typealias Key = GroupScopedStorage.UserDefaultsKey
    let sessionID: String

    func prepare(resources: DataSafetyResources) throws {
        let defaults = resources.defaults
        let group = AppShellUITestGroupDiscoveryReader.measurementGroup
        let member = PerformanceCollection.members[0]
        defaults.set(true, forKey: Self.onboarding)
        defaults.set(true, forKey: Self.prepared)
        defaults.set(group.id, forKey: Key.currentGroupId)
        defaults.set(group.name, forKey: Key.currentGroupName)
        GroupContextStore.upsert(group, defaults: defaults, notificationCenter: NotificationCenter())
        SelectedUserSelectionStore.setSelectedUser(groupId: group.id, userId: member.id,
                                                    userName: member.name, defaults: defaults)
        let selected = AppLaunchSelection.Snapshot(target: .group(id: group.id, name: group.name), memberID: member.id)
        try resources.persistence.saveLaunchSelection(selected)
        guard try resources.persistence.loadLaunchSelection() == selected else {
            throw PerformanceRequest.Failure.staleSelection
        }
        defaults.set(sessionID, forKey: Self.marker)
    }

    func verify(defaults: UserDefaults, suite: String) throws {
        guard let domain = defaults.persistentDomain(forName: suite),
              domain[Self.marker] as? String == sessionID else { throw Failure.session }
        let group = AppShellUITestGroupDiscoveryReader.measurementGroup
        let member = PerformanceCollection.members[0]
        guard domain[Key.diskPersistenceMigration] as? Bool == true,
              domain[Self.prepared] as? Bool == true,
              domain[Self.onboarding] as? Bool == true,
              domain[Key.currentGroupId] as? String == group.id,
              domain[Key.currentGroupName] as? String == group.name,
              let contexts = domain["GroupContextsById"] as? [String: Data],
              GroupContextStore.loadDict(defaults: defaults) == contexts,
              GroupContextStore.context(forGroupId: group.id, defaults: defaults) == group,
              let profiles = domain[Key.selectedUserByGroup] as? Data,
              defaults.data(forKey: Key.selectedUserByGroup) == profiles,
              SelectedUserSelectionStore.selectedUserId(groupId: group.id, defaults: defaults) == member.id
        else { throw Failure.selection }
    }
}
#endif
