import Foundation

nonisolated struct YearInReviewFilmRating: Equatable, Sendable {
    let value: Double
    let voteCount: Int
    let source: MovieTasteScoreSource

    var isEligible: Bool { voteCount >= YearInReviewClubRules.minimumVotes }
}

/// The group rating and individual statistics have independent denominators.
nonisolated struct YearInReviewFilmEvidence: Equatable, Sendable {
    let filmID: UUID
    let contributionCount: Int
    let individualCount: Int
    let individualSum: Double
    let rating: YearInReviewFilmRating?
    let deviation: Double?

    var individualAverage: Double? {
        individualCount > 0 ? individualSum / Double(individualCount) : nil
    }

    /// Also usable for a single film without retaining an annual list of all scores.
    init(_ film: YearInReviewFilm, recordMember: (UUID, Bool) -> Void = { _, _ in }) {
        filmID = film.id
        contributionCount = film.contributions.count
        var count = 0
        var sum = 0.0
        var fazitCount = 0
        var fazitSum = 0.0
        var mean = 0.0
        var squaredDifferences = 0.0
        for id in film.contributions.keys.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard let row = film.contributions[id] else { continue }
            recordMember(id, row.value != nil)
            guard let value = row.value else { continue }
            count += 1
            sum += value
            if row.source == .fazit {
                fazitCount += 1
                fazitSum += value
            }
            // Welford's update keeps identical fractional values at exactly zero variance.
            let delta = value - mean
            mean += delta / Double(count)
            squaredDifferences += delta * (value - mean)
        }
        individualCount = count
        individualSum = sum
        if fazitCount > 0 {
            rating = YearInReviewFilmRating(value: fazitSum / Double(fazitCount),
                                             voteCount: fazitCount, source: .fazit)
        } else if count > 0 {
            rating = YearInReviewFilmRating(value: sum / Double(count), voteCount: count, source: .criteria)
        } else {
            rating = nil
        }
        deviation = count >= YearInReviewClubRules.minimumVotes
            ? (max(0, squaredDifferences) / Double(count)).squareRoot()
            : nil
    }
}
