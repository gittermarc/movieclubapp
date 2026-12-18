import Foundation

nonisolated enum YearInReviewAbsence: Equatable, Sendable {
    case noFilms, noMembers, noContributions, noNumbers
    case insufficientRatingVotes, insufficientIndividualScores, noDisagreement
    case noKnownGenres
}

/// Count includes ties beyond the display limit. The prefix is not a tiebreaker.
nonisolated struct YearInReviewLeaders<Example: Equatable & Sendable>: Equatable, Sendable {
    let count: Int
    let examples: [Example]
    let reason: YearInReviewAbsence?

    init(count: Int, examples: [Example], ifEmpty: YearInReviewAbsence) {
        self.count = count
        self.examples = Array(examples.prefix(YearInReviewClubRules.exampleLimit))
        reason = count == 0 ? ifEmpty : nil
    }
}

nonisolated struct YearInReviewFrequency<Key: Equatable & Sendable>: Equatable, Sendable {
    let id: Key
    let filmCount: Int

    /// Input is in stable key order. Empty bins can never lead.
    static func leaders(
        in ordered: [Self], ifEmpty: YearInReviewAbsence
    ) -> YearInReviewLeaders<Self> {
        var maximum = 0
        var count = 0
        var examples: [Self] = []
        for entry in ordered where entry.filmCount > 0 {
            if entry.filmCount > maximum {
                maximum = entry.filmCount
                count = 0
                examples.removeAll(keepingCapacity: true)
            }
            guard entry.filmCount == maximum else { continue }
            count += 1
            if examples.count < YearInReviewClubRules.exampleLimit { examples.append(entry) }
        }
        return YearInReviewLeaders(count: count, examples: examples, ifEmpty: ifEmpty)
    }
}

/// Anchor tolerance to the true maximum. Pairwise near-equality is not transitive.
nonisolated struct YearInReviewFilmPeak {
    private nonisolated struct Bucket {
        var count = 0
        var examples: [YearInReviewFilmEvidence] = []

        mutating func add(_ film: YearInReviewFilmEvidence) {
            count += 1
            examples.append(film)
            examples.sort { $0.filmID.uuidString < $1.filmID.uuidString }
            if examples.count > YearInReviewClubRules.exampleLimit { examples.removeLast() }
        }
    }

    private var maximum: Double?
    private var buckets: [Double: Bucket] = [:]

    mutating func record(_ film: YearInReviewFilmEvidence, value: Double) {
        if let best = maximum {
            if best - value > YearInReviewClubRules.tolerance { return }
            if value - best > YearInReviewClubRules.tolerance { buckets.removeAll(keepingCapacity: true) }
        }
        maximum = max(maximum ?? value, value)
        buckets[value, default: Bucket()].add(film)
    }

    func leaders(ifEmpty: YearInReviewAbsence) -> YearInReviewLeaders<YearInReviewFilmEvidence> {
        var result = Bucket()
        var count = 0
        if let maximum {
            for (value, bucket) in buckets where maximum - value <= YearInReviewClubRules.tolerance {
                count += bucket.count
                for film in bucket.examples { result.add(film) }
            }
        }
        return YearInReviewLeaders(count: count, examples: result.examples, ifEmpty: ifEmpty)
    }
}
