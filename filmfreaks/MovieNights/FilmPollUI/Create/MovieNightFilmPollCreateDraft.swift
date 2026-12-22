import Foundation

/// Transient input. Neither the preset nor the movie collection is modified.
nonisolated struct MovieNightFilmPollCreateDraft: Equatable, Sendable {
    var invitation = MovieNightPollInvitationInput()
    var eventID: UUID?
    var presetID: UUID?
    var selectedMovieIDs: [UUID] = []
    var confirmsCandidates = false
}

nonisolated struct MovieNightFilmPollCandidateRow: Identifiable, Equatable, Sendable {
    var id: UUID { ref.movieId }
    let ref: MovieNightMovieRef
    let availability: MovieNightFilmPollCandidateAvailability
    var sourceIssue: String? = nil

    var unavailableReason: String? {
        if let sourceIssue { return sourceIssue }
        switch availability {
        case .available: return nil
        case .watched: return "Inzwischen gesehen · nicht wählbar"
        case .outsideGroup: return "Gehört nicht zum Backlog dieser Gruppe"
        case .removed: return "Nicht mehr im Backlog verfügbar"
        }
    }
}

/// Search and future visible subsets affect only this projection.
nonisolated enum MovieNightFilmPollCandidateCatalog {
    static func rows(candidates: MovieNightFilmPollCandidates, preset: MovieRoulettePreset?,
                     search: String = "", visibleMovieIDs: Set<UUID>? = nil) -> [MovieNightFilmPollCandidateRow] {
        let current = Dictionary(uniqueKeysWithValues: candidates.eligibleRefs.map { ($0.movieId, $0) })
        let refs = MovieRoulettePreset.deduplicatedMovieRefs(preset?.movieRefs ?? candidates.eligibleRefs)
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return refs.compactMap { original in
            guard visibleMovieIDs?.contains(original.movieId) != false else { return nil }
            let ref = current[original.movieId] ?? original
            guard query.isEmpty || ref.title.localizedCaseInsensitiveContains(query)
                || ref.year.localizedCaseInsensitiveContains(query) else { return nil }
            return .init(ref: ref, availability: candidates.availability(movieID: original.movieId))
        }
    }
}
