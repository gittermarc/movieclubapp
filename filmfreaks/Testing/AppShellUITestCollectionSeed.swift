#if DEBUG
import Foundation

@MainActor
enum AppShellUITestCollectionSeed {
    static func prepare(root: URL, persistence: PersistenceManager, groups: [String],
        movies: (String) -> [Movie], backlog: (String) -> [Movie], members: [User]) throws {
        let marker = "shell-collections-v1"
        guard try !AppShellUITestSessionSeed.isPrepared(marker, root: root) else { return }
        try AppShellUITestSessionSeed.begin(marker, root: root)
        var expectedMovies: [String: [Movie]] = [:]
        var expectedBacklog: [String: [Movie]] = [:]
        for group in groups {
            let watched = movies(group)
            let pending = backlog(group)
            expectedMovies[group] = watched
            expectedBacklog[group] = pending
            try persistence.saveMoviesImmediately(watched, groupId: group)
            try persistence.saveBacklogMoviesImmediately(pending, groupId: group)
            persistence.saveUsers(members, groupId: group)
        }
        persistence.flushPendingWritesForTesting()
        for group in groups {
            let savedMovies = try persistence.loadMoviesStrict(groupId: group)
            let savedBacklog = try persistence.loadBacklogMoviesStrict(groupId: group)
            guard savedMovies == expectedMovies[group], savedBacklog == expectedBacklog[group],
                  persistence.loadUsers(groupId: group) == members else {
                throw CocoaError(.fileWriteUnknown)
            }
        }
        try AppShellUITestSessionSeed.complete(marker, root: root)
    }
}
#endif
