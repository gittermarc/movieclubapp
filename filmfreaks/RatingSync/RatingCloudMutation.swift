import Foundation

/// Stable identity of a MovieRating record. A missing group is the existing local/legacy context.
nonisolated struct RatingMutationKey: Hashable, Codable, Sendable {
    let groupId: String?
    let movieId: UUID
    let reviewerId: UUID

    init(groupId: String?, movieId: UUID, reviewerId: UUID) {
        let trimmed = groupId?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.groupId = trimmed?.isEmpty == false ? trimmed : nil
        self.movieId = movieId
        self.reviewerId = reviewerId
    }

    private enum CodingKeys: String, CodingKey { case groupId, movieId, reviewerId }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            groupId: try values.decodeIfPresent(String.self, forKey: .groupId),
            movieId: try values.decode(UUID.self, forKey: .movieId),
            reviewerId: try values.decode(UUID.self, forKey: .reviewerId)
        )
    }
}

nonisolated enum RatingMutationOperation: String, Codable, Sendable {
    case upsert
    case delete
}

/// One local intention. Its ID, reviewer identity and payload timestamp survive every retry.
nonisolated struct RatingCloudMutation: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let key: RatingMutationKey
    let operation: RatingMutationOperation
    let rating: Rating?
    let createdAt: Date
}

nonisolated enum RatingMutationValidationError: Error, Equatable {
    case missingReviewerIdentity
    case missingUpsertPayload
    case unexpectedDeletePayload
    case reviewerIdentityMismatch
    case missingPayloadTimestamp
    case invalidTimestamp
}

extension RatingCloudMutation {
    func validate() throws {
        guard createdAt.timeIntervalSinceReferenceDate.isFinite else {
            throw RatingMutationValidationError.invalidTimestamp
        }
        switch operation {
        case .upsert:
            guard let rating else { throw RatingMutationValidationError.missingUpsertPayload }
            guard rating.reviewerId == key.reviewerId else {
                throw RatingMutationValidationError.reviewerIdentityMismatch
            }
            guard let updatedAt = rating.updatedAt else {
                throw RatingMutationValidationError.missingPayloadTimestamp
            }
            guard updatedAt.timeIntervalSinceReferenceDate.isFinite else {
                throw RatingMutationValidationError.invalidTimestamp
            }
        case .delete:
            guard rating == nil else { throw RatingMutationValidationError.unexpectedDeletePayload }
        }
    }
}
