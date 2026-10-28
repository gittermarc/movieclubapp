//
//  SelectedUserSelectionStore.swift
//  filmfreaks
//
//  Persists the user's "active member" selection per group so the user
//  doesn't have to re-select on every app launch.
//

import Foundation

/// Stores the selected user **per group** in `UserDefaults`.
///
/// Why not reuse `CurrentUserIdentityStore`?
/// - That one is intentionally "best effort" + global (used for notification suppression).
/// - Here we want deterministic restore behavior per group.
enum SelectedUserSelectionStore {

    private struct Entry: Codable, Equatable {
        var userIdLowercased: String?
        var userName: String?
    }

    private static let storageKey = GroupScopedStorage.UserDefaultsKey.selectedUserByGroup
    private static var revisions: [ObjectIdentifier: [String: UUID]] = [:]

    /// Process-local authority epoch. Returning to an earlier UUID never restores
    /// the rights of an opening attempt captured before that selection change.
    static func selectionRevision(groupId: String?, defaults: UserDefaults) -> UUID {
        let owner = ObjectIdentifier(defaults), group = groupKey(for: groupId)
        if let revision = revisions[owner]?[group] { return revision }
        let revision = UUID()
        revisions[owner, default: [:]][group] = revision
        return revision
    }

    // MARK: - Public API

    static func setSelectedUser(groupId: String?, userId: UUID?, userName: String?, defaults: UserDefaults = DataSafetyRuntime.defaults) {
        let gk = groupKey(for: groupId)
        var map = loadMap(defaults: defaults)

        let trimmedName = (userName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = Entry(
            userIdLowercased: userId?.uuidString.lowercased(),
            userName: trimmedName.isEmpty ? nil : trimmedName
        )
        let replacement: Entry? = entry.userIdLowercased == nil && entry.userName == nil ? nil : entry
        guard map[gk] != replacement else { return }
        let identityChanged = map[gk]?.userIdLowercased != replacement?.userIdLowercased

        // keep storage compact
        if entry.userIdLowercased == nil && entry.userName == nil {
            map.removeValue(forKey: gk)
        } else {
            map[gk] = entry
        }

        saveMap(map, defaults: defaults)
        if identityChanged { revisions[ObjectIdentifier(defaults), default: [:]][gk] = UUID() }
    }

    static func selectedUserId(groupId: String?, defaults: UserDefaults = DataSafetyRuntime.defaults) -> UUID? {
        let gk = groupKey(for: groupId)
        guard let raw = loadMap(defaults: defaults)[gk]?.userIdLowercased else { return nil }
        return UUID(uuidString: raw)
    }

    static func selectedUserName(groupId: String?, defaults: UserDefaults = DataSafetyRuntime.defaults) -> String? {
        let gk = groupKey(for: groupId)
        return loadMap(defaults: defaults)[gk]?.userName
    }

    // MARK: - Internals

    private static func groupKey(for groupId: String?) -> String {
        GroupScopedStorage.selectedUserGroupKey(for: groupId)
    }

    private static func loadMap(defaults: UserDefaults) -> [String: Entry] {
        guard let data = defaults.data(forKey: storageKey) else { return [:] }
        return (try? JSONDecoder().decode([String: Entry].self, from: data)) ?? [:]
    }

    private static func saveMap(_ map: [String: Entry], defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(map) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
