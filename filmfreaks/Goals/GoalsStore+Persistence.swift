import Foundation

extension GoalsStore {
    func yearlyGoalsStorageKey(for groupId: String?) -> String {
        GroupScopedStorage.UserDefaultsKey.yearlyGoals(groupId: groupId)
    }

    func customGoalsStorageKey(for groupId: String?) -> String {
        GroupScopedStorage.UserDefaultsKey.customGoals(groupId: groupId)
    }

    func readYearlyGoals(groupId: String?) -> [Int: Int] {
        if let data = userDefaults.data(forKey: yearlyGoalsStorageKey(for: groupId)),
           let decoded = try? JSONDecoder().decode([Int: Int].self, from: data) {
            return decoded
        }
        let ownerKey = GroupScopedStorage.UserDefaultsKey.yearlyGoalsLegacyMigrationOwner
        guard userDefaults.string(forKey: ownerKey) == nil,
              let data = userDefaults.data(forKey: legacyYearlyGoalsStorageKey),
              let decoded = try? JSONDecoder().decode([Int: Int].self, from: data) else { return [:] }
        userDefaults.set(data, forKey: yearlyGoalsStorageKey(for: groupId))
        userDefaults.set(GroupScopedStorage.syncGroupKey(for: groupId), forKey: ownerKey)
        return decoded
    }

    func readCustomGoals(groupId: String?) -> [ViewingCustomGoal] {
        guard let data = userDefaults.data(forKey: customGoalsStorageKey(for: groupId)),
              let payload = try? JSONDecoder().decode(ViewingCustomGoalsPayload.self, from: data) else { return [] }
        return stableDedupe(payload.goals)
    }

    func persistYearlyGoals(_ goals: [Int: Int], groupId: String?) {
        if let data = try? JSONEncoder().encode(goals) {
            userDefaults.set(data, forKey: yearlyGoalsStorageKey(for: groupId))
        }
    }

    func persistCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) {
        if let data = try? JSONEncoder().encode(payload) {
            userDefaults.set(data, forKey: customGoalsStorageKey(for: groupId))
        }
    }
}
