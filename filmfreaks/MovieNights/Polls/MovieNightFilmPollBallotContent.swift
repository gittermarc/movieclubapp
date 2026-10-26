import Foundation

nonisolated enum MovieNightFilmPollBallotState: String, Codable, Sendable {
    case submitted, withdrawn
}

nonisolated struct MovieNightFilmPollBallotContent: Codable, Equatable, Sendable {
    var schemaVersion = 1
    var kind = "film"
    let contentRevision: UUID
    let favoriteOptionIDs: [UUID]
    let state: MovieNightFilmPollBallotState
    static let keys: Set<String> = ["schemaVersion", "kind", "contentRevision", "favoriteOptionIDs", "state"]

    func validate(for content: MovieNightFilmPollContent) throws {
        let allowed = Set(content.options.map(\.id))
        guard schemaVersion == 1, kind == "film", contentRevision == content.contentRevision,
              Set(favoriteOptionIDs).count == favoriteOptionIDs.count,
              favoriteOptionIDs.allSatisfy({ allowed.contains($0) }),
              state != .withdrawn || favoriteOptionIDs.isEmpty else { throw MovieNightPollError.unreadable }
    }
}
