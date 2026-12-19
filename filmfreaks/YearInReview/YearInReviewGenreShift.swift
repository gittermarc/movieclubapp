import Foundation

nonisolated struct YearInReviewGenreShift: Equatable, Sendable {
    let id: Int
    let selectedCount: Int
    let previousCount: Int
    let percentagePoints: Double

    /// A shared denominator lets opposite shifts tie exactly, even for thirds.
    /// The catalog bounds the number of frequency rows and candidates.
    static func leaders(selected: YearInReviewGenres, previous: YearInReviewGenres) -> [Self] {
        let currentTotal = selected.coveredFilmCount
        let priorTotal = previous.coveredFilmCount
        guard YearInReviewComparisonRules.hasSample(currentTotal, priorTotal) else { return [] }
        let current = Dictionary(uniqueKeysWithValues: selected.frequencies.map { ($0.id, $0.filmCount) })
        let prior = Dictionary(uniqueKeysWithValues: previous.frequencies.map { ($0.id, $0.filmCount) })
        let denominator = Double(currentTotal) * Double(priorTotal)
        var maximum = 0.0
        var leaders: [Self] = []
        for id in Set(current.keys).union(prior.keys).sorted() {
            let count = current[id, default: 0]
            let previousCount = prior[id, default: 0]
            let delta = Double(count) * Double(priorTotal) - Double(previousCount) * Double(currentTotal)
            let magnitude = abs(delta)
            guard magnitude > 0, magnitude >= maximum else { continue }
            if magnitude > maximum {
                maximum = magnitude
                leaders.removeAll(keepingCapacity: true)
            }
            leaders.append(Self(id: id, selectedCount: count, previousCount: previousCount,
                                percentagePoints: 100 * delta / denominator))
        }
        return leaders
    }
}
