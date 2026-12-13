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
        let identifier = id?.uuidString.lowercased()
        if defaults.string(forKey: idKey) != identifier {
            defaults.set(identifier, forKey: idKey)
        }

        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let label = trimmed.isEmpty ? nil : trimmed
        if defaults.string(forKey: nameKey) != label {
            defaults.set(label, forKey: nameKey)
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
