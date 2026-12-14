import Foundation

nonisolated enum MovieTasteHeuristic {
    static let version = 1
    static let castLimit = 5
    static let directFazit = 8.0
    static let priorFilmCount = 3.0
    static let scoreSpan = 9.0

    static func centered(_ value: Double) -> Double {
        abs(value) < 1e-10 ? 0 : value
    }
}

nonisolated struct MovieTasteFilmEvidence: Equatable, Sendable {
    let contribution: MovieTasteContribution
    let watchedDate: Date?
    let deviation: Double?

    var isDirectSeed: Bool {
        guard contribution.source == .fazit, let value = contribution.value else { return false }
        return value >= MovieTasteHeuristic.directFazit
    }
}

nonisolated struct MovieTasteAffinity: Equatable, Sendable {
    let movieIDs: Set<UUID>
    let meanDeviation: Double

    var dampedDeviation: Double {
        let n = Double(movieIDs.count)
        return meanDeviation * n / (n + MovieTasteHeuristic.priorFilmCount)
    }

    var normalized: Double {
        min(1, max(-1, dampedDeviation / MovieTasteHeuristic.scoreSpan))
    }
}

nonisolated struct MovieTasteCriterionEvidence: Equatable, Sendable {
    let count: Int
    let meanStars: Double
}

nonisolated struct MovieTasteProfile: Equatable, Sendable {
    let films: [UUID: MovieTasteFilmEvidence]
    let numericFilmCount: Int
    let meanScore: Double?
    let aboveMean: Set<UUID>
    let belowMean: Set<UUID>
    let directSeeds: Set<UUID>
    let criteria: [RatingCriterion: MovieTasteCriterionEvidence]
    let affinities: [MovieTasteFeature: MovieTasteAffinity]
}
