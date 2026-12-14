import Foundation

nonisolated enum MovieTasteCalculator {
    static func calculate(_ input: MovieTasteInput, for audience: MovieTasteAudience) -> MovieTasteResult {
        let selected = audience.resolve(in: input.memberIDs)
        var builders: [UUID: MovieTasteProfileBuilder] = [:]
        if !selected.isEmpty {
            // Stable summation order independent of the order of the library.
            for id in input.films.keys.sorted(by: { $0.uuidString < $1.uuidString }) {
                guard let film = input.films[id] else { continue }
                for (member, row) in film.contributions where selected.contains(member) {
                    builders[member, default: MovieTasteProfileBuilder()].record(
                        movieID: id, film: film, contribution: row
                    )
                }
            }
        }
        var profiles: [UUID: MovieTasteProfile] = [:]
        var votes: [MovieTasteFeature: [UUID: Double]] = [:]
        var withNumbers = Set<UUID>()
        for id in selected {
            let profile = (builders[id] ?? MovieTasteProfileBuilder()).profile()
            profiles[id] = profile
            if profile.numericFilmCount > 0 { withNumbers.insert(id) }
            for (feature, affinity) in profile.affinities {
                votes[feature, default: [:]][id] = affinity.normalized
            }
        }
        return MovieTasteResult(
            version: MovieTasteHeuristic.version, scope: input.scope, audience: audience,
            profiles: profiles, membersWithNumbers: withNumbers,
            features: votes.mapValues { MovieTasteConsensus(values: $0, audienceCount: selected.count) }
        )
    }
}
