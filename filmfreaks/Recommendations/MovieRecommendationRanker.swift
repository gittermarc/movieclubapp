import Foundation

/// One evaluation for one audience. Neither the ranker nor its explanations
/// are shared between consumers of the public TMDb response.
nonisolated struct MovieRecommendationRanker: Sendable {
    let taste: MovieTasteResult?
    let mode: MovieRecommendationMode

    func external(_ pool: MovieRecommendationPool) -> [MovieRankedDiscovery] {
        guard let scores = scores(for: pool) else { return general(pool) }
        return MovieRecommendationDiversity.select(scores, mode: mode, limit: pool.limit)
    }

    /// One score per candidate. Only the bounded selection pass differs.
    func clubChoices(_ pool: MovieRecommendationPool) -> MovieRecommendationChoices {
        guard let scores = scores(for: pool) else {
            return MovieRecommendationChoices(standard: general(pool), exploration: nil)
        }
        let standard = MovieRecommendationDiversity.select(scores, mode: .standard, limit: pool.limit)
        guard standard.count > 1 else {
            return MovieRecommendationChoices(standard: standard, exploration: nil)
        }
        let varied = MovieRecommendationDiversity.select(scores, mode: .explore, limit: pool.limit)
        let changed = !standard.elementsEqual(varied) { $0.result.id == $1.result.id }
        return MovieRecommendationChoices(standard: standard, exploration: changed ? varied : nil)
    }

    private func general(_ pool: MovieRecommendationPool) -> [MovieRankedDiscovery] {
        pool.candidates.prefix(pool.limit).map {
            MovieRankedDiscovery(result: $0.result, score: nil, reasons: [.general])
        }
    }

    private func scores(for pool: MovieRecommendationPool) -> [MovieScoredDiscovery]? {
        // PR02 validates the whole attribution or drops it as a unit.
        guard let seeds = pool.seeds else { return nil }
        let applicable: MovieTasteResult? = taste.flatMap { seeds.accepts($0) ? $0 : nil }
        let signals: [Int: MovieRecommendationSignal] = seeds.localIDs.compactMapValues { id in
            applicable.flatMap { MovieRecommendationFormula.seedSignal(id, taste: $0) }
        }
        return pool.candidates.map { score($0, signals: signals, profile: applicable) }
    }

    /// Eligibility and the input tie order belong to the local host.
    /// No source positions, diversity pass or shelf limit apply here.
    func local(_ candidates: [MovieLocalCandidate]) -> [MovieRankedLocal] {
        var seen = Set<UUID>()
        var ranked: [MovieRankedLocal] = []
        for candidate in candidates where seen.insert(candidate.id).inserted {
            let match = MovieRecommendationFormula.match(candidate.features, taste: taste, weight: 1)
            let reasons: [MovieRecommendationReason] = match.map { [.features($0)] } ?? []
            ranked.append(MovieRankedLocal(id: candidate.id, score: match?.points, reasons: reasons))
        }
        return ranked.sorted { ($0.score ?? 0) > ($1.score ?? 0) }
    }

    private func score(_ candidate: MovieDiscoveryCandidate, signals: [Int: MovieRecommendationSignal],
                       profile: MovieTasteResult?) -> MovieScoredDiscovery {
        let sources = candidate.origins.map {
            MovieRecommendationFormula.source($0, signal: signals[$0.seedID])
        }
        var reasons = sources.map { MovieRecommendationReason.source($0) }
        if sources.count > 1 {
            // Explain the extra summands without adding the same points again.
            let additional = sources.dropFirst().reduce(0.0) { $0 + $1.points }
            reasons.append(.multipleSources(seedIDs: sources.map { $0.origin.seedID },
                                            additionalPoints: additional))
        }
        var score = sources.reduce(0.0) { $0 + $1.points }
        let features = Set(candidate.genres.map { MovieTasteFeature.genre($0) })
        if let match = MovieRecommendationFormula.match(features, taste: profile,
                                                        weight: MovieRecommendationFormula.featureWeight) {
            score += match.points
            reasons.append(.features(match))
        }
        return MovieScoredDiscovery(candidate: candidate, score: score, reasons: reasons)
    }
}

nonisolated struct MovieScoredDiscovery: Sendable {
    let candidate: MovieDiscoveryCandidate
    let score: Double
    let reasons: [MovieRecommendationReason]
}

nonisolated struct MovieRecommendationChoices: Sendable {
    let standard: [MovieRankedDiscovery]
    let exploration: [MovieRankedDiscovery]?
}
