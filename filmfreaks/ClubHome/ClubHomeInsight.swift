import Foundation

/// Value-only evidence for one daily Club insight. Counts retain the Stats sample.
nonisolated enum ClubHomeInsight: Sendable, Hashable {
    case tasteTwins(ClubHomePairInsight)
    case frictionPair(ClubHomePairInsight)
    case strictestReviewer(ClubHomeReviewerBiasInsight)
    case mostGenerousReviewer(ClubHomeReviewerBiasInsight)
    case hotTakeReviewer(ClubHomeHotTakeInsight)

    var kind: ClubHomeInsightKind {
        switch self {
        case .tasteTwins: return .tasteTwins
        case .frictionPair: return .frictionPair
        case .strictestReviewer: return .strictestReviewer
        case .mostGenerousReviewer: return .mostGenerousReviewer
        case .hotTakeReviewer: return .hotTakeReviewer
        }
    }

    var sampleCount: Int {
        switch self {
        case .tasteTwins(let value), .frictionPair(let value):
            return value.sharedMoviesCount
        case .strictestReviewer(let value), .mostGenerousReviewer(let value):
            return value.comparableRatingsCount
        case .hotTakeReviewer(let value):
            return value.comparableRatingsCount
        }
    }
}

nonisolated enum ClubHomeInsightKind: String, CaseIterable, Sendable, Hashable {
    case tasteTwins
    case frictionPair
    case strictestReviewer
    case mostGenerousReviewer
    case hotTakeReviewer
}

nonisolated struct ClubHomePairInsight: Sendable, Hashable {
    let firstReviewerName: String
    let secondReviewerName: String
    let sharedMoviesCount: Int
    let averageDifference: Double
}

nonisolated struct ClubHomeReviewerBiasInsight: Sendable, Hashable {
    let reviewerName: String
    let comparableRatingsCount: Int
    let averageBias: Double
}

nonisolated struct ClubHomeHotTakeInsight: Sendable, Hashable {
    let reviewerName: String
    let hotTakeCount: Int
    let comparableRatingsCount: Int
    let hotTakeRate: Double
    let averageAbsoluteDeviation: Double
}
