import Foundation

/// Local editor identity. Names never participate in draft lookup.
nonisolated struct RatingDraftKey: Hashable, Codable, Sendable {
    let groupId: String?
    let movieId: UUID
    let reviewerId: UUID

    init(groupId: String?, movieId: UUID, reviewerId: UUID) {
        self.groupId = Self.canonicalGroupId(groupId)
        self.movieId = movieId
        self.reviewerId = reviewerId
    }

    static func canonicalGroupId(_ groupId: String?) -> String? {
        let trimmed = groupId?.trimmingCharacters(in: .whitespacesAndNewlines)
        let nonempty = trimmed?.isEmpty == false ? trimmed : nil
        return nonempty.flatMap { UUID(uuidString: $0)?.uuidString.lowercased() ?? $0 }
    }

    private nonisolated enum CodingKeys: String, CodingKey { case groupId, movieId, reviewerId }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            groupId: try values.decodeIfPresent(String.self, forKey: .groupId),
            movieId: try values.decode(UUID.self, forKey: .movieId),
            reviewerId: try values.decode(UUID.self, forKey: .reviewerId)
        )
    }
}

/// Unsubmitted values. In particular, comment whitespace and paragraphs are untouched.
nonisolated struct RatingDraftContent: Codable, Equatable, Sendable {
    var scores: [RatingCriterion: Int]
    var fazitScore: Int?
    var comment: String

    init(scores: [RatingCriterion: Int] = [:], fazitScore: Int? = nil, comment: String = "") {
        self.scores = scores
        self.fazitScore = fazitScore
        self.comment = comment
    }
}

/// Every edit has a new revision; id continues to identify the same draft lineage.
nonisolated struct RatingDraft: Codable, Equatable, Identifiable, Sendable {
    static let currentSchemaVersion = 1
    let schemaVersion: Int
    let id: UUID
    var revision: UUID
    let key: RatingDraftKey
    var content: RatingDraftContent
    var updatedAt: Date
    var baseline: Rating?

    init(
        id: UUID = UUID(), revision: UUID = UUID(), key: RatingDraftKey,
        content: RatingDraftContent, updatedAt: Date, baseline: Rating?
    ) {
        schemaVersion = Self.currentSchemaVersion
        self.id = id
        self.revision = revision
        self.key = key
        self.content = content
        self.updatedAt = updatedAt
        self.baseline = baseline
    }
}

/// Compare submitted meaning. Cloud timestamps, record IDs, display names and
/// filling a legacy reviewer identity do not themselves change an editable rating.
nonisolated enum RatingDraftBaseline {
    static func matches(_ lhs: Rating?, _ rhs: Rating?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): return true
        case (.some(let lhs), .some(let rhs)):
            let sameReviewer = lhs.reviewerId == rhs.reviewerId || lhs.reviewerId == nil || rhs.reviewerId == nil
            let sameScores = RatingCriterion.allCases.allSatisfy {
                lhs.scores[$0, default: 0] == rhs.scores[$0, default: 0]
            }
            return sameReviewer && sameScores && (lhs.comment ?? "") == (rhs.comment ?? "")
                && lhs.fazitScore == rhs.fazitScore
        default: return false
        }
    }
}
