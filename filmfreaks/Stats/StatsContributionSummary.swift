import Foundation

nonisolated private struct StatsProfileContributions {
    var movieIDs = Set<UUID>()
    var count = 0
    var scores: [Double] = []

    mutating func record(movieID: UUID, score: Double?) {
        movieIDs.insert(movieID)
        count += 1
        if let score { scores.append(score) }
    }
}

/// One pass over filtered contributions. Film order and repeated IDs are
/// significant for score weighting. Only a profile's movie count deduplicates IDs.
nonisolated struct StatsContributionSummary {
    private(set) var activeKeys = Set<String>()
    private(set) var totalCount = 0
    private(set) var ratedMovieCount = 0
    private(set) var allActiveCount = 0
    private(set) var allMembersCount = 0
    private(set) var scoresByMovie: [[Double]] = []
    private(set) var userStats: [UUID: StatsUserStats] = [:]

    init(movies: [Movie], users: [User], reviewers: StatsReviewerIndex, score: (Rating) -> Double?) {
        var profiles = Array(repeating: StatsProfileContributions(), count: users.count)
        var moviesByReviewerCount: [Int: Int] = [:]
        scoresByMovie.reserveCapacity(movies.count)
        for movie in movies {
            var keys = Set<String>()
            var scores: [Double] = []
            scores.reserveCapacity(movie.ratings.count)
            for rating in movie.ratings {
                let key = reviewers.key(for: rating)
                let value = score(rating)
                if let value { scores.append(value) }
                keys.insert(key)
                if let indices = reviewers.profileIndices[key] {
                    for index in indices { profiles[index].record(movieID: movie.id, score: value) }
                }
            }
            scoresByMovie.append(scores)
            guard !keys.isEmpty else { continue }
            totalCount += movie.ratings.count
            ratedMovieCount += 1
            activeKeys.formUnion(keys)
            moviesByReviewerCount[keys.count, default: 0] += 1
            if !reviewers.memberKeys.isEmpty && reviewers.memberKeys.isSubset(of: keys) {
                allMembersCount += 1
            }
        }
        // Every film's keys are a subset of the final union. Equal size proves
        // complete coverage even when the last film introduces another reviewer.
        allActiveCount = moviesByReviewerCount[activeKeys.count] ?? 0
        for (user, profile) in zip(users, profiles) {
            userStats[user.id] = StatsUserStats(movieCount: profile.movieIDs.count,
                ratingsCount: profile.count, averageRating: RatingCalculation.average(profile.scores),
                numericRatingsCount: profile.scores.count)
        }
    }
}
