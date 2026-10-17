import Foundation

/// Fetched tokens are committed only after the corresponding merged JSON is durable.
@MainActor
struct MovieCloudBaselineTokenCheckpoint {
    private var commits: [String: [@MainActor () -> Void]] = [:]

    mutating func append(groupId: String?, commit: @escaping @MainActor () -> Void) {
        commits[GroupScopedStorage.syncGroupKey(for: groupId), default: []].append(commit)
    }

    mutating func commit(groupId: String?) {
        let pending = commits.removeValue(forKey: GroupScopedStorage.syncGroupKey(for: groupId)) ?? []
        for action in pending { action() }
    }

    mutating func discard(groupId: String?) {
        commits.removeValue(forKey: GroupScopedStorage.syncGroupKey(for: groupId))
    }
}
