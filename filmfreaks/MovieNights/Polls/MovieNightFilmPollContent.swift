import Foundation

nonisolated enum MovieNightPollKind: String, Codable, Sendable { case date, film }

nonisolated struct MovieNightPollFilmOption: Codable, Equatable, Sendable, Identifiable {
    let id: UUID
    let movieRef: MovieNightMovieRef

    init(id: UUID = UUID(), movieRef: MovieNightMovieRef) {
        self.id = id
        self.movieRef = movieRef
    }
}

/// Copied publication metadata. It is never a live preset lookup.
nonisolated struct MovieNightFilmPollSource: Codable, Equatable, Sendable {
    let presetID: UUID
    let name: String
}

nonisolated struct MovieNightFilmPollContent: Codable, Equatable, Sendable {
    var schemaVersion = 1
    var kind = "film"
    let contentRevision: UUID
    let eventID: UUID
    /// PR 09 must explicitly compare this with the target's then-current movie.
    let originalSuggestedMovie: MovieNightMovieRef?
    let options: [MovieNightPollFilmOption]
    let source: MovieNightFilmPollSource?
    static let keys: Set<String> = ["schemaVersion", "kind", "contentRevision", "eventID",
        "originalSuggestedMovie", "options", "source"]

    func validate() throws {
        guard schemaVersion == 1, kind == "film",
              options.count >= MovieNightPollLimits.minimumOptions,
              options.count <= MovieNightFilmPollLimits.maximumOptions,
              Set(options.map(\.id)).count == options.count,
              Set(options.map { $0.movieRef.movieId }).count == options.count else {
            throw MovieNightPollError.invalidInput("Eine Filmabstimmung benötigt zwei bis zwanzig unterschiedliche Filme.")
        }
    }

    /// Identity and lifecycle only: current membership/backlog authority belongs
    /// to the existing store and is rechecked at its asynchronous boundaries.
    func validateTarget(_ event: MovieNightEvent, creatorID: UUID, creating: Bool) throws {
        guard event.id == eventID, event.status != .cancelled, event.completionPayload == nil,
              event.planningIssue == nil, event.schedulingIssue == nil else {
            throw MovieNightPollError.conflict
        }
        if creating {
            guard event.proposerUserId == creatorID else { throw MovieNightPollError.permissionDenied }
            guard event.suggestedMovie == originalSuggestedMovie else { throw MovieNightPollError.conflict }
        }
    }
}

nonisolated enum MovieNightFilmPollLimits { static let maximumOptions = 20 }
