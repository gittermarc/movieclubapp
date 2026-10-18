//
//  CurrentUserIdentityStore.swift
//  filmfreaks
//
//  Best-effort identity of the currently selected user.
//  Used to suppress notifications for the user's own actions.
//

import Foundation

enum CurrentUserIdentityStore {

    private static let idKey = "ff.currentUser.id.v1"
    private static let nameKey = "ff.currentUser.name.v1"

    static func setCurrentUser(id: UUID?, name: String?, defaults: UserDefaults = DataSafetyRuntime.defaults) {
        if let id {
            defaults.set(id.uuidString.lowercased(), forKey: idKey)
        } else {
            defaults.removeObject(forKey: idKey)
        }

        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            defaults.removeObject(forKey: nameKey)
        } else {
            defaults.set(trimmed, forKey: nameKey)
        }
    }

    static func currentUserId(defaults: UserDefaults = DataSafetyRuntime.defaults) -> UUID? {
        guard let raw = defaults.string(forKey: idKey) else { return nil }
        return UUID(uuidString: raw)
    }

    static func currentUserName(defaults: UserDefaults = DataSafetyRuntime.defaults) -> String? {
        defaults.string(forKey: nameKey)
    }
}
