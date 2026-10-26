import Foundation

/// Uses only the existing pure Stats computation, without constructing a StatsViewModel.
nonisolated enum ClubHomeInsightBuilder {
    static func build(
        movies: [Movie],
        users: [User],
        ratingDisplayMode: RatingDisplayMode,
        now: Date,
        calendar: Calendar,
        timeZone: TimeZone
    ) -> ClubHomeInsight? {
        let dynamics = StatsSnapshotBuilder.computeTasteDynamics(
            movies: movies,
            users: users,
            displayedScore: { RatingCalculation.value(for: $0, displayMode: ratingDisplayMode) },
            reviewerKey: { reviewerKey(for: $0, users: users) }
        )
        let available = candidates(from: dynamics)
        guard !available.isEmpty else { return nil }

        var localCalendar = calendar
        localCalendar.timeZone = timeZone
        let referenceDay = localCalendar.startOfDay(for: Date(timeIntervalSince1970: 0))
        let currentDay = localCalendar.startOfDay(for: now)
        guard let dayNumber = localCalendar.dateComponents(
            [.day], from: referenceDay, to: currentDay
        ).day else { return nil }

        // Calendar days rotate the fixed candidate order, including across DST and years.
        // No process-seeded Swift Hasher, random generator or persisted selection is used.
        let index = ((dayNumber % available.count) + available.count) % available.count
        return available[index]
    }

    private static func candidates(from snapshot: StatsTasteDynamicsSnapshot) -> [ClubHomeInsight] {
        var result: [ClubHomeInsight] = []
        if let value = snapshot.tasteTwins {
            result.append(.tasteTwins(pair(value)))
        }
        if let value = snapshot.frictionPair {
            result.append(.frictionPair(pair(value)))
        }
        if let value = snapshot.strictestReviewer {
            result.append(.strictestReviewer(bias(value)))
        }
        if let value = snapshot.mostGenerousReviewer {
            result.append(.mostGenerousReviewer(bias(value)))
        }
        if let value = snapshot.hotTakeReviewer {
            result.append(.hotTakeReviewer(ClubHomeHotTakeInsight(
                reviewerName: value.reviewerName,
                hotTakeCount: value.hotTakeCount,
                comparableRatingsCount: value.comparableRatingsCount,
                hotTakeRate: value.hotTakeRate,
                averageAbsoluteDeviation: value.averageAbsoluteDeviation
            )))
        }
        return result
    }

    private static func pair(_ value: StatsTastePairInsight) -> ClubHomePairInsight {
        ClubHomePairInsight(
            firstReviewerName: value.firstReviewerName,
            secondReviewerName: value.secondReviewerName,
            sharedMoviesCount: value.sharedMoviesCount,
            averageDifference: value.averageDifference
        )
    }

    private static func bias(_ value: StatsReviewerBiasInsight) -> ClubHomeReviewerBiasInsight {
        ClubHomeReviewerBiasInsight(
            reviewerName: value.reviewerName,
            comparableRatingsCount: value.comparableRatingsCount,
            averageBias: value.averageBias
        )
    }

    /// Matches the identity closure used by StatsSnapshotBuilder.computeSnapshot.
    private static func reviewerKey(for rating: Rating, users: [User]) -> String {
        if let reviewerID = rating.reviewerId {
            return "id:\(reviewerID.uuidString.lowercased())"
        }
        let canonical = rating.reviewerName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !canonical.isEmpty, let match = users.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == canonical
        }) {
            return "id:\(match.id.uuidString.lowercased())"
        }
        return "name:\(canonical)"
    }
}
