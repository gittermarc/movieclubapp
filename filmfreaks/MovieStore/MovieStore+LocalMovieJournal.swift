import Foundation

internal extension MovieStore {
    /// Older save intentions may omit their payload. They are usable only while
    /// their exact film still exists in the captured group's readable cache.
    func resolvedMovieJournalEntries(groupId: String?, watched: [Movie], backlog: [Movie]) throws -> [MovieCloudDirtyJournalEntry] {
        let entries = try movieDirtyJournal.entriesStrict(groupId: groupId)
        guard entries.contains(where: { $0.operation == .save && $0.movie == nil }) else { return entries }

        let cached = Dictionary((watched + backlog).map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let backlogIDs = Set(backlog.map(\.id))
        return try entries.map { entry in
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
        guard !entries.isEmpty else { return (watched, backlog) }

        // The resolver supplies every save payload. A payload with no explicit
        // destination still needs the original backlog membership during replay.
        let needsMembership = entries.contains { $0.operation == .save && $0.isBacklog == nil }
        let cachedBacklogIDs: Set<UUID> = needsMembership ? Set(backlog.map(\.id)) : []
        let cachedWatched = watched
        let cachedBacklog = backlog
        var watched = watched
        var backlog = backlog
        for entry in entries {
            watched.removeAll { $0.id == entry.movieId }
            backlog.removeAll { $0.id == entry.movieId }
            if entry.operation == .save {
                guard var movie = entry.movie else {
                    throw NSError(domain: "MovieCloudDirtyJournal", code: 2, userInfo: [
                        NSLocalizedDescriptionKey: "Eine ausstehende Filmänderung kann aus dem lokalen Cache nicht wiederhergestellt werden."
                    ])
                }
                // Movie journal payloads can predate separate rating ACKs. The
                // rating cache/journal owns those values, not a Movie retry.
                // A transfer can have written watched before a backlog cache
                // failure. Its destination cache owns newer rating ACKs; an old
                // duplicate in the source cache must not win by array order.
                let goesToBacklog = entry.isBacklog ?? cachedBacklogIDs.contains(entry.movieId)
                let destination = goesToBacklog ? cachedBacklog : cachedWatched
                let fallback = goesToBacklog ? cachedWatched : cachedBacklog
                movie.ratings = destination.first(where: { $0.id == movie.id })?.ratings
                    ?? fallback.first(where: { $0.id == movie.id })?.ratings ?? movie.ratings
                if goesToBacklog { backlog.append(movie) }
                else { watched.append(movie) }
            }
        }
        return (watched, backlog)
    }
}
