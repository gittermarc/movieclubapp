import Foundation

internal extension MovieStore {
    /// Older save intentions may omit their payload. They are usable only while
    /// their exact film still exists in the captured group's readable cache.
    func resolvedMovieJournalEntries(groupId: String?, watched: [Movie], backlog: [Movie]) throws -> [MovieCloudDirtyJournalEntry] {
        let cached = Dictionary((watched + backlog).map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let backlogIDs = Set(backlog.map(\.id))
        return try movieDirtyJournal.entriesStrict(groupId: groupId).map { entry in
            guard entry.operation == .save, entry.movie == nil else { return entry }
            guard let movie = cached[entry.movieId],
                  movie.groupId == nil || GroupScopedStorage.syncGroupKey(for: movie.groupId) == GroupScopedStorage.syncGroupKey(for: groupId) else {
                throw NSError(domain: "MovieCloudDirtyJournal", code: 2, userInfo: [
                    NSLocalizedDescriptionKey: "Eine ausstehende Filmänderung kann aus dem lokalen Cache nicht wiederhergestellt werden."
                ])
            }
            return MovieCloudDirtyJournalEntry(
                movieId: entry.movieId, operation: entry.operation, token: entry.token,
                updatedAt: entry.updatedAt, isBacklog: entry.isBacklog ?? backlogIDs.contains(entry.movieId), movie: movie
            )
        }
    }

    /// Movie deletes may already be durable in the existing movie journal while
    /// its debounced JSON snapshot is still old. Replay presence before ratings,
    /// so a rating alone can never restore a locally removed film after restart.
    func restoreMovieJournalBaseline(
        watched: [Movie], backlog: [Movie], groupId: String?
    ) throws -> (watched: [Movie], backlog: [Movie]) {
        // Inspect the journal even when cloud writes are disabled. Corrupt retry
        // state must never be replaced with a new, apparently empty baseline.
        let entries = try resolvedMovieJournalEntries(groupId: groupId, watched: watched, backlog: backlog)
        let cachedRatings = Dictionary(
            (watched + backlog).map { ($0.id, $0.ratings) }, uniquingKeysWith: { _, last in last }
        )
        let cachedMovies = Dictionary((watched + backlog).map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let cachedBacklogIDs = Set(backlog.map(\.id))
        var watched = watched
        var backlog = backlog
        for entry in entries {
            watched.removeAll { $0.id == entry.movieId }
            backlog.removeAll { $0.id == entry.movieId }
            if entry.operation == .save {
                guard var movie = entry.movie ?? cachedMovies[entry.movieId] else {
                    throw NSError(domain: "MovieCloudDirtyJournal", code: 2, userInfo: [
                        NSLocalizedDescriptionKey: "Eine ausstehende Filmänderung kann aus dem lokalen Cache nicht wiederhergestellt werden."
                    ])
                }
                // Movie journal payloads can predate separate rating ACKs. The
                // rating cache/journal owns those values, not a Movie retry.
                movie.ratings = cachedRatings[movie.id] ?? movie.ratings
                if entry.isBacklog ?? cachedBacklogIDs.contains(entry.movieId) { backlog.append(movie) }
                else { watched.append(movie) }
            }
        }
        return (watched, backlog)
    }
}
