import Foundation

/// Scoped to one computation. Explicit IDs always win, including former members.
nonisolated struct StatsReviewerIndex {
    private var keysByID: [UUID: String] = [:]
    private var firstKeyByName: [String: String] = [:]
    private(set) var memberKeys = Set<String>()
    private(set) var profileIndices: [String: [Int]] = [:]

    init(users: [User]) {
        for (index, user) in users.enumerated() {
            let key = Self.idKey(user.id)
            let name = Self.normalized(user.name)
            let alias = "name:\(name)"
            keysByID[user.id] = key
            memberKeys.insert(key)
            profileIndices[key, default: []].append(index)
            // Legacy profile totals also accept an empty name. Coverage does not.
            profileIndices[alias, default: []].append(index)
            if !name.isEmpty {
                memberKeys.insert(alias)
                if firstKeyByName[name] == nil { firstKeyByName[name] = key }
            }
        }
    }

    func key(for rating: Rating) -> String {
        if let id = rating.reviewerId { return keysByID[id] ?? Self.idKey(id) }
        let name = Self.normalized(rating.reviewerName)
        return firstKeyByName[name] ?? "name:\(name)"
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func idKey(_ id: UUID) -> String {
        "id:\(id.uuidString.lowercased())"
    }
}
