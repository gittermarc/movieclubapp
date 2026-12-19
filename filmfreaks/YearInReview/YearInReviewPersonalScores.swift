import Foundation

/// Only pairs involving the selected member. Every input row is already
/// unique per local film and current member, including criteria fallbacks.
nonisolated struct YearInReviewPersonalScores {
    private nonisolated struct Pair {
        var count = 0
        var absoluteSum = 0.0

        mutating func add(_ difference: Double) {
            count += 1
            absoluteSum += abs(difference)
        }
    }

    private var pairs: [UUID: Pair] = [:]
    private(set) var numericCount = 0
    private(set) var scoreSum = 0.0
    private(set) var comparableFilmCount = 0
    private(set) var best = YearInReviewPersonalPeak<YearInReviewPersonalScore>()
    private(set) var gaps = YearInReviewPersonalPeak<YearInReviewPersonalGap>()

    mutating func record(
        _ film: YearInReviewFilm, own: YearInReviewContribution, memberID: UUID,
        checkpoint: () throws -> Void
    ) rethrows {
        guard let value = own.value else { return }
        numericCount += 1
        scoreSum += value
        let score = YearInReviewPersonalScore(filmID: film.id, value: value, source: own.source)
        best.record(score, id: film.id, value: value)

        var otherCount = 0
        var otherSum = 0.0
        for id in film.contributions.keys.sorted(by: { $0.uuidString < $1.uuidString }) where id != memberID {
            try checkpoint()
            guard let other = film.contributions[id]?.value else { continue }
            otherCount += 1
            otherSum += other
            pairs[id, default: Pair()].add(value - other)
        }
        guard otherCount > 0 else { return }
        comparableFilmCount += 1
        let gap = YearInReviewPersonalGap(filmID: film.id, value: value,
            otherAverage: otherSum / Double(otherCount), otherCount: otherCount)
        let distance = abs(gap.difference)
        if distance > YearInReviewClubRules.tolerance {
            gaps.record(gap, id: film.id, value: distance)
        }
    }

    func similarities(checkpoint: () throws -> Void) rethrows -> (
        eligibleCount: Int, leaders: YearInReviewPersonalLeaders<YearInReviewPersonalPeer>
    ) {
        var count = 0
        var closest = YearInReviewPersonalPeak<YearInReviewPersonalPeer>()
        for (id, pair) in pairs {
            try checkpoint()
            guard pair.count >= YearInReviewPersonalRules.minimumSharedFilms else { continue }
            count += 1
            let mean = pair.absoluteSum / Double(pair.count)
            // Criteria in thirds can put an exact boundary one ULP above 1.4.
            let limit = YearInReviewPersonalRules.maximumAverageDifference
            guard mean - limit <= YearInReviewClubRules.tolerance else { continue }
            let peer = YearInReviewPersonalPeer(memberID: id, sharedFilmCount: pair.count,
                                                averageDifference: min(mean, limit))
            // The largest negative distance is the smallest positive distance or zero.
            closest.record(peer, id: id, value: -mean)
        }
        return (count, closest.leaders())
    }
}
