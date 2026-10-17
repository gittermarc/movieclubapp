import CloudKit
import Foundation

extension CloudKitRatingStore {
    /// Kept for legacy migration callers. Each item has a separately checked result;
    /// independent records still run if another item fails. No operation-level success
    /// is treated as proof that every record was saved.
    func saveRatingsBatch(
        _ items: [(rating: Rating, movieId: UUID)], groupId: String?
    ) async throws {
        var succeeded: [Int] = []
        var failed: [RatingCloudBatchItemFailure] = []
        for (index, item) in items.enumerated() {
            do {
                try await saveRating(item.rating, movieId: item.movieId, groupId: groupId)
                succeeded.append(index)
            } catch {
                failed.append(RatingCloudBatchItemFailure(
                    index: index, movieId: item.movieId,
                    reviewerId: stableReviewerId(for: item.rating, groupId: groupId), error: error
                ))
            }
        }
        if !failed.isEmpty { throw RatingCloudBatchError(succeededIndices: succeeded, failures: failed) }
    }

    /// Existing productive calls stay direct until PR 3. Input timestamps survive;
    /// only legacy nil timestamps are prepared once for this invocation.
    func saveRating(_ rating: Rating, movieId: UUID, groupId: String?) async throws {
        let mutation = try RatingMutationFactory.makeUpsert(
            rating: rating, movieId: movieId, groupId: groupId, now: Date()
        )
        let result = try await cloudTransport().send(mutation)
        if case .conflict(let serverRating) = result {
            throw RatingCloudConflictError(serverRating: serverRating)
        }
    }

    func deleteRating(movieId: UUID, groupId: String?, reviewerId: UUID) async throws {
        let mutation = RatingMutationFactory.makeDelete(
            movieId: movieId, groupId: groupId, reviewerId: reviewerId, now: Date()
        )
        let result = try await cloudTransport().send(mutation)
        if case .conflict(let serverRating) = result {
            throw RatingCloudConflictError(serverRating: serverRating)
        }
    }

    private func cloudTransport() -> CloudKitRatingTransport {
        CloudKitRatingTransport(access: recordAccess ?? CloudKitRatingRecordAccess(container: container))
    }
}
