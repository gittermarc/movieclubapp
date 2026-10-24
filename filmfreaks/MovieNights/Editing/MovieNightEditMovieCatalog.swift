import Foundation

/// The existing backlog/legacy assignment is authoritative. Duplicate identities
/// and identities also in Gesehen are not new selection sources.
nonisolated enum MovieNightEditMovieCatalog {
    static func choices(backlog: [Movie], watched: [Movie], groupID: String) -> [Movie] {
        let index = MovieRouletteBacklogIndex(backlogMovies: backlog, activeGroupId: groupID)
        let counts = Dictionary(grouping: backlog, by: \.id).mapValues(\.count)
        let watchedIDs = Set(watched.map(\.id))
        return index.presetManagementMovies.filter { counts[$0.id] == 1 && !watchedIDs.contains($0.id) }
    }
}
