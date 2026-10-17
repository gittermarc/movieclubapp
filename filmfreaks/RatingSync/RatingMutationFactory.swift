import Foundation

/// Legacy names are resolved at enqueue time only. Retries use the persisted reviewer ID.
@MainActor
enum RatingMutationFactory {
    static func makeUpsert(
        rating: Rating,
        movieId: UUID,
        groupId: String?,
        now: Date,
        mutationID: UUID = UUID()
    ) throws -> RatingCloudMutation {
        var prepared = rating
        let groupKey = GroupScopedStorage.syncGroupKey(for: groupId)
        if prepared.reviewerId == nil {
            guard !StableID.canonical(prepared.reviewerName).isEmpty else {
                throw RatingMutationValidationError.missingReviewerIdentity
            }
            prepared.reviewerId = StableID.deterministicUUID(
                forName: prepared.reviewerName,
                groupId: groupKey
            )
        }
        if prepared.updatedAt == nil { prepared.updatedAt = now }
        guard let reviewerId = prepared.reviewerId else {
            throw RatingMutationValidationError.missingReviewerIdentity
        }
        let mutation = RatingCloudMutation(
            id: mutationID,
            key: RatingMutationKey(groupId: groupId, movieId: movieId, reviewerId: reviewerId),
            operation: .upsert,
            rating: prepared,
            createdAt: now
        )
        try mutation.validate()
        return mutation
    }

    static func makeDelete(
        movieId: UUID,
        groupId: String?,
        reviewerId: UUID,
        now: Date,
        mutationID: UUID = UUID()
    ) -> RatingCloudMutation {
        RatingCloudMutation(
            id: mutationID,
            key: RatingMutationKey(groupId: groupId, movieId: movieId, reviewerId: reviewerId),
            operation: .delete,
            rating: nil,
            createdAt: now
        )
    }
}
