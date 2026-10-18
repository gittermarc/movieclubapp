import Foundation

extension GoalsStore {
    static func preview() -> GoalsStore {
        // Never construct the live CloudKit singleton for a preview/test environment.
        guard let defaults = UserDefaults(suiteName: "GoalsPreview.\(UUID().uuidString)") else {
            preconditionFailure("Isolierte Preview-Einstellungen konnten nicht geöffnet werden.")
        }
        return GoalsStore(userDefaults: defaults, cloudStore: PreviewGoalsCloudStore())
    }
}

private struct PreviewGoalsCloudStore: GoalsCloudSyncing {
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] { [:] }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws {}
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        ViewingCustomGoalsPayload()
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws {}
}
