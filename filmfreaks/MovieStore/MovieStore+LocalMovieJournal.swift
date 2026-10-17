import Foundation

internal extension MovieStore {
    /// Movie deletes may already be durable in the existing movie journal while
    /// its debounced JSON snapshot is still old. Replay presence before ratings,
    /// so a rating alone can never restore a locally removed film after restart.
    func restoreMovieJournalBaseline(
        watched: [Movie], backlog: [Movie], groupId: String?
    ) -> (watched: [Movie], backlog: [Movie]) {
        guard cloudStore != nil else { return (watched, backlog) }
        let cachedRatings = Dictionary(
            (watched + backlog).map { ($0.id, $0.ratings) }, uniquingKeysWith: { _, last in last }
        )
        var watched = watched
        var backlog = backlog
        for entry in movieDirtyJournal.entries(groupId: groupId) {
            watched.removeAll { $0.id == entry.movieId }
            backlog.removeAll { $0.id == entry.movieId }
            if entry.operation == .save, var movie = entry.movie {
                // Movie journal payloads can predate separate rating ACKs. The
                // rating cache/journal owns those values, not a Movie retry.
                movie.ratings = cachedRatings[movie.id] ?? movie.ratings
                if entry.isBacklog == true { backlog.append(movie) }
                else { watched.append(movie) }
            }
        }
        return (watched, backlog)
    }
}
