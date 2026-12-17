import Foundation

/// Greedy selection over at most the PR02 page budget. Counts describe only
/// slots already assigned in this run. No pairwise candidate comparisons.
nonisolated struct MovieRecommendationDiversity {
    private var sources: [Int: Int] = [:]
    private var genres: [Int: Int] = [:]

    nonisolated private struct Cost {
        let source: Double
        let genre: Double

        var total: Double { source + genre }
    }

    static func select(_ scores: [MovieScoredDiscovery], mode: MovieRecommendationMode,
                       limit: Int) -> [MovieRankedDiscovery] {
        // The stable sort preserves validated first occurrence (plan, page slot)
        // on ties. A tie after adjustment keeps the higher base rank.
        var remaining = scores.sorted { $0.score > $1.score }
        var history = Self()
        var result: [MovieRankedDiscovery] = []
        while result.count < limit, let leader = remaining.first {
            let baseline = history.cost(leader.candidate, mode: mode)
            var best = 0
            var cost = baseline
            for index in remaining.indices.dropFirst() {
                let entry = remaining[index]
                let trial = history.cost(entry.candidate, mode: mode)
                if entry.score - trial.total > remaining[best].score - cost.total {
                    best = index
                    cost = trial
                }
            }
            let winner = remaining.remove(at: best)
            var reasons = winner.reasons
            if best != 0 {
                let change = history.change(from: baseline, to: cost, displaced: leader.candidate)
                reasons.append(.diversity(change))
            }
            history.record(winner.candidate)
            result.append(MovieRankedDiscovery(result: winner.candidate.result,
                                               score: winner.score, reasons: reasons))
        }
        return result
    }

    private func change(from baseline: Cost, to cost: Cost,
                        displaced: MovieDiscoveryCandidate) -> MovieRecommendationChange {
        let seeds = displaced.origins.map(\.seedID).filter { sources[$0] != nil }
        let repeated = displaced.genres.filter { genres[$0] != nil }
        return MovieRecommendationChange(sourceAdvantage: baseline.source - cost.source,
                                         genreAdvantage: baseline.genre - cost.genre,
                                         repeatedSeedIDs: baseline.source > cost.source ? seeds : [],
                                         repeatedGenreIDs: baseline.genre > cost.genre ? repeated : [])
    }

    private func cost(_ candidate: MovieDiscoveryCandidate, mode: MovieRecommendationMode) -> Cost {
        // The least represented origin is sufficient, even if the same film
        // also appears under a frequently used source.
        let count = candidate.origins.map { sources[$0.seedID] ?? 0 }.min() ?? 0
        let sum = candidate.genres.reduce(0.0) { $0 + repetition(genres[$1] ?? 0) }
        let mean = sum / Double(max(1, candidate.genres.count))
        return Cost(source: (mode == .standard ? 0.06 : 0.26) * repetition(count),
                    genre: (mode == .standard ? 0.04 : 0.18) * mean)
    }

    private func repetition(_ count: Int) -> Double {
        Double(count) / Double(count + 1)
    }

    private mutating func record(_ candidate: MovieDiscoveryCandidate) {
        for origin in candidate.origins { sources[origin.seedID, default: 0] += 1 }
        for id in candidate.genres { genres[id, default: 0] += 1 }
    }
}
