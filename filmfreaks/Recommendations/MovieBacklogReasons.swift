import Foundation

nonisolated struct MovieBacklogMatch: Equatable, Sendable {
    let score: Double
    let reason: String?
}

/// Only a local, positive contribution can support a recommendation.
/// Keep individual votes and the evidence index out of the rendered rows.
nonisolated struct MovieBacklogReasons {
    private let taste: MovieTasteResult
    private var multipleFilms: [MovieTasteFeature: Bool] = [:]

    init(taste: MovieTasteResult) {
        self.taste = taste
    }

    mutating func reason(for result: MovieRankedLocal, movie: Movie) -> String? {
        guard result.id == movie.id, case .features(let match)? = result.reasons.first else { return nil }
        if match.signal.hasConflict {
            return "Bei diesen Merkmalen gehen eure Vorlieben auseinander."
        }
        guard match.points > 0 else { return nil }
        var best: MovieRecommendationFact?
        for fact in match.facts where fact.signal.strength > 0 && !fact.signal.hasConflict {
            if let current = best {
                if fact.signal.strength < current.signal.strength { continue }
                // PR03 supplies ascending IDs within each role.
                if fact.signal.strength == current.signal.strength,
                   priority(fact.feature) >= priority(current.feature) { continue }
            }
            best = fact
        }
        guard let feature = best?.feature else { return nil }
        let shared = description(of: feature, in: movie)
        if case .subset = taste.audience {
            // A small group may have only one contributor. Describe the
            // shared fact without quoting a verdict or asserting agreement.
            return hasMultipleFilms(for: feature)
                ? "Grundlage sind frühere Filme \(shared)."
                : "Grundlage ist ein früherer Film \(shared)."
        }
        if hasMultipleFilms(for: feature) {
            return "Mehrere Filme \(shared) erhielten überdurchschnittliche Bewertungen."
        }
        return "Ein Film \(shared) erhielt eine überdurchschnittliche Bewertung."
    }

    private func priority(_ feature: MovieTasteFeature) -> Int {
        switch feature {
        case .director: 0
        case .cast: 1
        case .genre: 2
        case .keyword: 3
        }
    }

    /// Two reviews of the same film can never justify the plural. Resolve
    /// this once per feature from PR01's existing membership and film indices.
    private mutating func hasMultipleFilms(for feature: MovieTasteFeature) -> Bool {
        if let known = multipleFilms[feature] { return known }
        var first: UUID?
        for (member, value) in taste.features[feature]?.values ?? [:] where value > 0 {
            guard let profile = taste.profiles[member], let affinity = profile.affinities[feature] else { continue }
            for id in affinity.movieIDs where profile.aboveMean.contains(id) {
                if let first, id != first {
                    multipleFilms[feature] = true
                    return true
                }
                first = id
            }
        }
        multipleFilms[feature] = false
        return false
    }

    private func description(of feature: MovieTasteFeature, in movie: Movie) -> String {
        switch feature {
        case .director(let id):
            guard let name = name(for: id, in: movie.directors) else { return "mit derselben Regie" }
            return "unter der Regie von \(name)"
        case .cast(let id):
            guard let name = name(for: id, in: movie.cast) else { return "mit einem gemeinsamen Besetzungsmitglied" }
            return "mit \(name) in der Besetzung"
        case .genre(let id):
            guard let genre = MovieSelectionGenre.catalog.first(where: { $0.id == id }) else {
                return "aus demselben Genre"
            }
            return "aus dem Genre „\(genre.name)“"
        case .keyword:
            // Keyword text and IDs can be enriched independently.
            return "mit demselben Schlagwort"
        }
    }

    private func name(for id: Int, in people: [CastMember]?) -> String? {
        let names = Set((people ?? []).filter { $0.personId == id }.map {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty })
        return names.count == 1 ? names.first : nil
    }
}
