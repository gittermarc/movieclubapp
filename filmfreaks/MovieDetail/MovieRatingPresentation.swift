//
//  MovieRatingPresentation.swift
//  filmfreaks
//
//  Pure ordering and aggregation helpers for movie ratings.
//

import Foundation

nonisolated struct MovieRatingGroupSummary: Equatable, Sendable {
    /// All saved contributions, including reviews without a numeric score.
    let ratingsCount: Int
    let criteriaRatingsCount: Int
    let averageRating: Double?
    let averageFazit: Double?
    let fazitRatingsCount: Int
    let criterionAverages: [RatingCriterion: Double]
    let criterionRatingsCounts: [RatingCriterion: Int]

    init(ratings: [Rating]) {
        ratingsCount = ratings.count

        criteriaRatingsCount = ratings.compactMap(\.averageScoreNormalizedTo10).count
        averageRating = RatingCalculation.criteriaAverage(ratings: ratings)

        fazitRatingsCount = ratings.compactMap(\.fazitScore).count
        averageFazit = RatingCalculation.fazitAverage(ratings: ratings)

        var averages: [RatingCriterion: Double] = [:]
        var counts: [RatingCriterion: Int] = [:]

        for criterion in RatingCriterion.allCases {
            let values = ratings.compactMap { rating -> Double? in
                let score = rating.scores[criterion] ?? 0
                return score > 0 ? Double(score) : nil
            }

            counts[criterion] = values.count

            averages[criterion] = RatingCalculation.average(values)
        }

        criterionAverages = averages
        criterionRatingsCounts = counts
    }
}

nonisolated enum MovieRatingPresentation {

    static func scoreText(_ score: Double?) -> String {
        guard let score else {
            return "Nicht vergeben"
        }

        return String(format: "%.1f / 10", score)
    }

    static func missingCriteriaText(ratingsCount: Int) -> String {
        ratingsCount == 0 ? "Noch keine Bewertungen" : "Kriterien nicht vergeben"
    }

    static func orderedRatings(
        _ ratings: [Rating],
        selectedUserID: UUID?,
        selectedUserName: String?,
        members: [User] = []
    ) -> [Rating] {
        let ownRatingID = currentRating(
            in: ratings, selectedUserID: selectedUserID,
            selectedUserName: selectedUserName, members: members
        )?.id
        return ratings.sorted { lhs, rhs in
            let lhsIsCurrentUser = lhs.id == ownRatingID
            let rhsIsCurrentUser = rhs.id == ownRatingID

            if lhsIsCurrentUser != rhsIsCurrentUser {
                return lhsIsCurrentUser
            }

            let nameOrder = lhs.reviewerName.localizedCaseInsensitiveCompare(rhs.reviewerName)
            if nameOrder != .orderedSame {
                return nameOrder == .orderedAscending
            }

            return (lhs.updatedAt ?? .distantPast) > (rhs.updatedAt ?? .distantPast)
        }
    }

    static func belongsToCurrentUser(
        _ rating: Rating,
        selectedUserID: UUID?,
        selectedUserName: String?,
        ratings: [Rating],
        members: [User]
    ) -> Bool {
        rating.id == currentRating(
            in: ratings, selectedUserID: selectedUserID,
            selectedUserName: selectedUserName, members: members
        )?.id
    }

    private static func currentRating(
        in ratings: [Rating], selectedUserID: UUID?, selectedUserName: String?, members: [User]
    ) -> Rating? {
        guard let selectedUserID else { return nil }
        return OwnMovieRatingResolver.rating(
            in: ratings, reviewerId: selectedUserID, reviewerName: selectedUserName ?? "",
            members: members
        )
    }
}
