import Foundation

nonisolated enum MovieRecommendationMode: Equatable, Sendable {
    case standard
    case explore
}

/// Aggregate evidence only. A missing signal differs from measured neutrality.
nonisolated struct MovieRecommendationSignal: Equatable, Sendable {
    let mean: Double
    let strength: Double
    let support: Int
    let audienceCount: Int
    let positiveCount: Int
    let negativeCount: Int

    var coverage: Double { Double(support) / Double(audienceCount) }
    var hasConflict: Bool { positiveCount > 0 && negativeCount > 0 }

    init?(_ consensus: MovieTasteConsensus) {
        guard let mean = consensus.mean, consensus.audienceCount > 0 else { return nil }
        self.mean = mean
        strength = MovieRecommendationFormula.strength(mean: mean, support: consensus.values.count,
                                                         conflict: consensus.hasConflict)
        support = consensus.values.count
        audienceCount = consensus.audienceCount
        positiveCount = consensus.positiveCount
        negativeCount = consensus.negativeCount
    }
}

nonisolated struct MovieRecommendationFact: Equatable, Sendable {
    let feature: MovieTasteFeature
    let signal: MovieRecommendationSignal
}

/// Facts explain one combined match. They are never added as separate votes.
nonisolated struct MovieRecommendationMatch: Equatable, Sendable {
    let facts: [MovieRecommendationFact]
    let signal: MovieRecommendationSignal
    let points: Double
}

nonisolated struct MovieRecommendationSource: Equatable, Sendable {
    let origin: MovieDiscoveryOrigin
    let signal: MovieRecommendationSignal?
    let points: Double
}

/// Signed differences in repetition cost against the displaced base leader.
nonisolated struct MovieRecommendationChange: Equatable, Sendable {
    let sourceAdvantage: Double
    let genreAdvantage: Double
    // These IDs contributed to a higher cost for the displaced film.
    // An unknown genre of the selected film cannot be called a new genre.
    let repeatedSeedIDs: [Int]
    let repeatedGenreIDs: [Int]
}

nonisolated enum MovieRecommendationReason: Equatable, Sendable {
    case source(MovieRecommendationSource)
    case multipleSources(seedIDs: [Int], additionalPoints: Double)
    case features(MovieRecommendationMatch)
    case diversity(MovieRecommendationChange)
    case general
}

nonisolated struct MovieRankedDiscovery: Equatable, Sendable {
    let result: TMDbMovieResult
    /// Base rank before selection. No score for unverified or general data.
    let score: Double?
    let reasons: [MovieRecommendationReason]
}

nonisolated struct MovieRankedLocal: Equatable, Sendable {
    let id: UUID
    let score: Double?
    let reasons: [MovieRecommendationReason]
}
