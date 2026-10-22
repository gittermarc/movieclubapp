import Foundation

/// Protects edits/removals made after an already running movie request began,
/// including writes that have since been acknowledged and left the movie journal.
@MainActor
struct MoviePresenceRefreshState {
    private struct Change {
        let revision: UInt64
        let entry: CloudMovieEntry?
    }
    private(set) var revision: UInt64 = 0
    private var changes: [String: [UUID: Change]] = [:]

    func revision(movieID: UUID, groupId: String?) -> UInt64 {
        changes[GroupScopedStorage.syncGroupKey(for: groupId)]?[movieID]?.revision ?? 0
    }

    mutating func record(
        oldList: [Movie], newList: [Movie], watched: [Movie], backlog: [Movie], groupId: String?
    ) {
        let old = Dictionary(oldList.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let new = Dictionary(newList.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let changed = Set(old.keys).union(new.keys).filter { old[$0] != new[$0] }
        guard !changed.isEmpty else { return }
        revision += 1
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        for movieId in changed {
            let entry: CloudMovieEntry?
            if let movie = watched.first(where: { $0.id == movieId }) {
                entry = CloudMovieEntry(movie: movie, isBacklog: false)
            } else if let movie = backlog.first(where: { $0.id == movieId }) {
                entry = CloudMovieEntry(movie: movie, isBacklog: true)
            } else {
                entry = nil
            }
            changes[group, default: [:]][movieId] = Change(revision: revision, entry: entry)
        }
    }

    func overlay(_ entries: [CloudMovieEntry], groupId: String?, startedAt startRevision: UInt64) -> [CloudMovieEntry] {
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        var result = entries
        for (movieId, change) in changes[group] ?? [:] where change.revision > startRevision {
            result.removeAll { $0.movie.id == movieId }
            if let entry = change.entry { result.append(entry) }
        }
        return result
    }
}
