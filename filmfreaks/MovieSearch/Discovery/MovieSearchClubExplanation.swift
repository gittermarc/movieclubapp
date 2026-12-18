import Foundation

/// One card in one consumer's club row. Titles come only from the active
/// local plan. Neither a score nor a genre alone establishes a TMDb source.
nonisolated struct MovieSearchClubExplanation: Equatable, Sendable {
    let summary: String
    let details: [String]
    // Reset the disclosure on a perspective change even for identical origins.
    private let perspective: MovieRecommendationPerspective

    init(ranked: MovieRankedDiscovery?, plan: MovieDiscoverySeedPlan,
         perspective: MovieRecommendationPerspective = .club) {
        self.perspective = perspective
        guard let ranked, ranked.score?.isFinite == true, !ranked.reasons.contains(.general),
              let sources = Self.sources(for: ranked, in: plan) else {
            summary = "Ein Vorschlag von TMDb"
            details = []
            return
        }

        let names = sources.entries.map { $0.title }
        if sources.endpoint == .similar {
            summary = "Ähnlich wie „\(names[0])“"
        } else if names.count == 1 {
            summary = perspective == .personal
                ? "Vorgeschlagen zu „\(names[0])“"
                : "TMDb empfiehlt den Film zu „\(names[0])“"
        } else {
            summary = "Vorgeschlagen zu „\(names[0])“ und „\(names[1])“"
        }

        var extra: [String] = []
        if perspective == .club, let genre = Self.supportedGenre(in: ranked) {
            extra.append("Filme aus dem Genre „\(genre)“ schneiden bei euch überdurchschnittlich ab.")
        }
        if names.count == 3 {
            extra.append("TMDb schlägt den Film auch zu „\(names[2])“ vor.")
        } else if names.count == 2 {
            let first = sources.entries[0].position
            let second = sources.entries[1].position
            if first == second {
                extra.append("In beiden TMDb-Listen steht der Film auf Platz \(first).")
            } else {
                extra.append("Bei TMDb steht der Film in der ersten Liste auf Platz \(first), in der zweiten auf Platz \(second).")
            }
        }
        if ranked.reasons.contains(where: { reason in
            if case .diversity = reason { return true }
            return false
        }) {
            // The repeated IDs describe the displaced film, never this one.
            extra.append("Für mehr Abwechslung steht dieser Film weiter vorn.")
        }
        details = extra
    }

    private typealias Entry = (title: String, position: Int)

    private static func sources(for ranked: MovieRankedDiscovery, in plan: MovieDiscoverySeedPlan)
        -> (endpoint: MovieDiscoveryOrigin.Source, entries: [Entry])? {
        let origins = ranked.reasons.compactMap { reason -> MovieDiscoveryOrigin? in
            guard case .source(let source) = reason else { return nil }
            return source.origin
        }
        guard let endpoint = origins.first?.source, origins.allSatisfy({
            $0.movieID == ranked.result.id && $0.source == endpoint && $0.position > 0
                && $0.position <= MovieDiscoveryResponse.recommendationBudget
                && $0.seedID != ranked.result.id && (endpoint != .similar || $0.seedID == plan.ids.first)
        }) else { return nil }
        var entries: [Entry] = []
        for (id, name) in zip(plan.ids, plan.titles) {
            guard let source = origins.first(where: { $0.seedID == id }) else { continue }
            let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, !entries.contains(where: { $0.title == title }) else { return nil }
            entries.append((title, source.position))
        }
        guard entries.count == origins.count else { return nil }
        return (endpoint, entries)
    }

    /// Only explain a positive contribution supported by at least two
    /// members without opposition on this actual, known genre.
    private static func supportedGenre(in ranked: MovieRankedDiscovery) -> String? {
        guard let genres = ranked.result.genre_ids else { return nil }
        var best: (name: String, strength: Double)?
        for reason in ranked.reasons {
            guard case .features(let match) = reason, match.points > 0 else { continue }
            for fact in match.facts {
                let signal = fact.signal
                guard case .genre(let id) = fact.feature, genres.contains(id),
                      signal.positiveCount >= 2, !signal.hasConflict,
                      signal.strength > (best?.strength ?? 0),
                      let genre = MovieSelectionGenre.catalog.first(where: { $0.id == id }) else { continue }
                best = (genre.name, signal.strength)
            }
        }
        return best?.name
    }
}
