import Foundation

/// Short-lived protection for requests that began before a local edit or its acknowledgement.
/// Pending journal entries remain protected independently of this request revision.
nonisolated struct MovieRatingRefreshState {
    private nonisolated struct Change {
        let revision: UInt64
        let mutation: RatingCloudMutation
    }

    private(set) var revision: UInt64 = 0
    private var changes: [RatingMutationKey: Change] = [:]

    mutating func record(_ mutation: RatingCloudMutation) {
        revision += 1
        changes[mutation.key] = Change(revision: revision, mutation: mutation)
    }

    mutating func recordServerRating(_ rating: Rating?, for key: RatingMutationKey) {
        record(RatingCloudMutation(
            id: UUID(), key: key, operation: rating == nil ? .delete : .upsert,
            rating: rating, createdAt: rating?.updatedAt ?? Date()
        ))
    }

    func protectedMutations(
        groupId: String?, startedAt startRevision: UInt64,
        pending: [RatingCloudMutation]
    ) -> [RatingCloudMutation] {
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        var result = changes.filter {
            GroupScopedStorage.syncGroupKey(for: $0.key.groupId) == group && $0.value.revision > startRevision
        }.mapValues(\.mutation)
        for mutation in pending where GroupScopedStorage.syncGroupKey(for: mutation.key.groupId) == group {
            result[mutation.key] = mutation
        }
        return Array(result.values)
    }
}
