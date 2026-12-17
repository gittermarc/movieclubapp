import Foundation

/// Versioned separately from PR01. See MOVIE_RECOMMENDATIONS_CONTRACT.md.
nonisolated enum MovieRecommendationFormula {
    static let version = 1
    static let rankOffset = 9.0
    static let seedWeight = 0.5
    static let featureWeight = 0.3

    static func strength(mean: Double, support: Int, conflict: Bool) -> Double {
        let n = Double(support)
        return min(1, max(-1, mean)) * n / (n + 1) * (conflict ? 0.5 : 1)
    }

    static func seedSignal(_ id: UUID, taste: MovieTasteResult) -> MovieRecommendationSignal? {
        let votes = taste.profiles.compactMapValues { profile -> Double? in
            guard let film = profile.films[id], let delta = film.deviation else { return nil }
            // A high explicit verdict can support this seed even with a
            // single film. Never turn a below-baseline verdict into approval.
            let points = film.isDirectSeed && delta >= 0 ? max(delta, 1) : delta
            return min(1, max(-1, points / MovieTasteHeuristic.scoreSpan))
        }
        return MovieRecommendationSignal(MovieTasteConsensus(values: votes, audienceCount: taste.profiles.count))
    }

    static func source(_ origin: MovieDiscoveryOrigin,
                       signal: MovieRecommendationSignal?) -> MovieRecommendationSource {
        let rank = (rankOffset + 1) / (rankOffset + Double(origin.position))
        let points = rank * (1 + seedWeight * (signal?.strength ?? 0))
        return MovieRecommendationSource(origin: origin, signal: signal, points: points)
    }

    static func match(_ features: Set<MovieTasteFeature>, taste: MovieTasteResult?,
                      weight: Double) -> MovieRecommendationMatch? {
        guard let taste, !features.isEmpty,
              let signal = MovieRecommendationSignal(taste.match(features)) else { return nil }
        let facts = features.compactMap { feature -> MovieRecommendationFact? in
            guard let consensus = taste.features[feature],
                  let value = MovieRecommendationSignal(consensus) else { return nil }
            return MovieRecommendationFact(feature: feature, signal: value)
        }.sorted { lhs, rhs in
            if lhs.feature.role != rhs.feature.role { return lhs.feature.role.rawValue < rhs.feature.role.rawValue }
            return lhs.feature.id < rhs.feature.id
        }
        return MovieRecommendationMatch(facts: facts, signal: signal, points: weight * signal.strength)
    }
}
