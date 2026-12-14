import Foundation

nonisolated private struct MovieTasteFeatureTotals {
    var movieIDs = Set<UUID>()
    var sum = 0.0

    mutating func record(_ id: UUID, value: Double) {
        if movieIDs.insert(id).inserted { sum += value }
    }

    func affinity(relativeTo mean: Double) -> MovieTasteAffinity {
        let delta = sum / Double(movieIDs.count) - mean
        return .init(movieIDs: movieIDs, meanDeviation: MovieTasteHeuristic.centered(delta))
    }
}

nonisolated private struct MovieTasteStars {
    var count = 0
    var sum = 0.0

    mutating func record(_ stars: Int) {
        count += 1
        sum += Double(stars)
    }
}

/// Accumulates one member's rows only. A feature's mean deviation can be
/// recovered from its sum and count once the member's baseline is known.
nonisolated struct MovieTasteProfileBuilder {
    private var rows: [UUID: (MovieTasteContribution, Date?)] = [:]
    private var features: [MovieTasteFeature: MovieTasteFeatureTotals] = [:]
    private var stars: [RatingCriterion: MovieTasteStars] = [:]
    private var numericCount = 0
    private var sum = 0.0

    mutating func record(movieID: UUID, film: MovieTasteFilm, contribution: MovieTasteContribution) {
        rows[movieID] = (contribution, film.watchedDate)
        guard let value = contribution.value else { return }
        sum += value
        numericCount += 1
        for feature in film.features {
            features[feature, default: MovieTasteFeatureTotals()].record(movieID, value: value)
        }
        for (criterion, score) in contribution.criteria {
            stars[criterion, default: MovieTasteStars()].record(score)
        }
    }

    func profile() -> MovieTasteProfile {
        let mean = numericCount == 0 ? nil : sum / Double(numericCount)
        var above = Set<UUID>()
        var below = Set<UUID>()
        var direct = Set<UUID>()
        var films: [UUID: MovieTasteFilmEvidence] = [:]
        for (id, row) in rows {
            var deviation: Double?
            if let value = row.0.value, let mean {
                let delta = MovieTasteHeuristic.centered(value - mean)
                deviation = delta
                if delta > 0 { above.insert(id) }
                if delta < 0 { below.insert(id) }
            }
            let evidence = MovieTasteFilmEvidence(contribution: row.0, watchedDate: row.1, deviation: deviation)
            films[id] = evidence
            if evidence.isDirectSeed { direct.insert(id) }
        }
        var affinities: [MovieTasteFeature: MovieTasteAffinity] = [:]
        if let mean, numericCount >= 2 {
            affinities = features.mapValues { $0.affinity(relativeTo: mean) }
        }
        return MovieTasteProfile(
            films: films, numericFilmCount: numericCount, meanScore: mean,
            aboveMean: above, belowMean: below, directSeeds: direct,
            criteria: stars.mapValues {
                MovieTasteCriterionEvidence(count: $0.count, meanStars: $0.sum / Double($0.count))
            },
            affinities: affinities
        )
    }
}
