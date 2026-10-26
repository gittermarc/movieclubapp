import Foundation

nonisolated enum MovieNightFilmPollCandidateAvailability: String, Codable, Sendable {
    case available, watched, outsideGroup, removed
}

/// Ephemeral value projection of the existing stores. Legacy group assignment is
/// intentionally delegated to the same index as roulette; no film is created.
nonisolated struct MovieNightFilmPollCandidates: Sendable {
    let groupID: String
    let eligibleRefs: [MovieNightMovieRef]
    let eligibleMovieIDs: Set<UUID>
    private let availabilityByID: [UUID: MovieNightFilmPollCandidateAvailability]

    init(groupID: String, backlogMovies: [Movie], watchedMovies: [Movie] = []) {
        self.groupID = groupID
        let watchedIndex = MovieRouletteBacklogIndex(backlogMovies: watchedMovies, activeGroupId: groupID)
        let watchedIDs = Set(watchedIndex.candidates.map(\.id))
        let index = MovieRouletteBacklogIndex(backlogMovies: backlogMovies, activeGroupId: groupID)
        let datedIDs = Set(backlogMovies.filter { $0.watchedDate != nil }.map(\.id))
        let unavailableWatched = watchedIDs.union(datedIDs)
        var seen: Set<UUID> = []
        eligibleRefs = index.candidates.compactMap { candidate in
            guard !unavailableWatched.contains(candidate.id), seen.insert(candidate.id).inserted else { return nil }
            return candidate.movieRef
        }
        eligibleMovieIDs = Set(eligibleRefs.map(\.movieId))
        var states: [UUID: MovieNightFilmPollCandidateAvailability] = [:]
        for movie in backlogMovies + watchedMovies { states[movie.id] = .outsideGroup }
        for id in unavailableWatched { states[id] = .watched }
        for id in eligibleMovieIDs { states[id] = .available }
        availabilityByID = states
    }

    func availability(movieID: UUID) -> MovieNightFilmPollCandidateAvailability {
        availabilityByID[movieID] ?? .removed
    }

    /// Validates a previously bound result without consulting live stores or
    /// replacing unavailable historical candidates with empty defaults.
    init(groupID: String, frozenCounts: [MovieNightFilmPollCount], eligibleRefs: [MovieNightMovieRef]) throws {
        guard Set(eligibleRefs.map(\.movieId)).count == eligibleRefs.count,
              Set(frozenCounts.map { $0.option.movieRef.movieId }).count == frozenCounts.count else {
            throw MovieNightPollError.unreadable
        }
        self.groupID = groupID
        self.eligibleRefs = eligibleRefs
        eligibleMovieIDs = Set(eligibleRefs.map(\.movieId))
        availabilityByID = Dictionary(uniqueKeysWithValues: frozenCounts.map { ($0.option.movieRef.movieId, $0.availability) })
        guard Set(frozenCounts.filter(\.isSelectable).map { $0.option.movieRef.movieId }) == eligibleMovieIDs else {
            throw MovieNightPollError.unreadable
        }
    }

    func options(selectedMovieIDs: [UUID], optionIDsByMovieID: [UUID: UUID] = [:]) throws -> [MovieNightPollFilmOption] {
        let refs = Dictionary(uniqueKeysWithValues: eligibleRefs.map { ($0.movieId, $0) })
        var seen: Set<UUID> = []
        var result: [MovieNightPollFilmOption] = []
        for id in selectedMovieIDs where seen.insert(id).inserted {
            guard let ref = refs[id] else {
                throw MovieNightPollError.invalidInput("Ein ausgewählter Film gehört nicht mehr zum zulässigen Backlog dieser Gruppe.")
            }
            result.append(.init(id: optionIDsByMovieID[id] ?? UUID(), movieRef: ref))
        }
        guard result.count >= MovieNightPollLimits.minimumOptions,
              result.count <= MovieNightFilmPollLimits.maximumOptions,
              Set(result.map(\.id)).count == result.count else {
            throw MovieNightPollError.invalidInput("Bitte wähle zwei bis zwanzig unterschiedliche Filme.")
        }
        return result
    }

    func options(preset: MovieRoulettePreset, selectedMovieIDs: [UUID]? = nil,
                 optionIDsByMovieID: [UUID: UUID] = [:]) throws -> [MovieNightPollFilmOption] {
        guard preset.groupId == groupID else { throw MovieNightPollError.invalidContext }
        let presetIDs = Set(preset.movieRefs.map(\.movieId))
        let selected = selectedMovieIDs ?? preset.movieRefs.map(\.movieId)
        guard selected.allSatisfy({ presetIDs.contains($0) }) else {
            throw MovieNightPollError.invalidInput("Die gewählten Filme gehören nicht zu dieser gespeicherten Auswahl.")
        }
        return try options(selectedMovieIDs: selected, optionIDsByMovieID: optionIDsByMovieID)
    }
}
