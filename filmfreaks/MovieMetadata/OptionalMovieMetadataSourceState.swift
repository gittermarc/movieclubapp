import Foundation

/// Small local source tokens, not movie payloads or a transport/domain queue.
/// Tokens survive relaunch so negative receipts cannot retry on every startup.
@MainActor
struct OptionalMovieMetadataSourceState {
    nonisolated private struct Source: Codable, Equatable {
        let id: UUID
        let tmdbID: Int?
        let movieGroupID: String?
    }
    private struct Entry {
        let source: Source
        let castID: UUID
    }
    private let defaults: UserDefaults
    private var groupKey: String
    private var entries: [String: Entry] = [:]
    private var storageKey: String { "FilmFreaks.optionalMovieMetadata.sources.v1.\(groupKey)" }

    init(defaults: UserDefaults, groupId: String?) {
        self.defaults = defaults
        groupKey = GroupScopedStorage.syncGroupKey(for: groupId)
        restore()
    }

    mutating func selectGroup(_ groupId: String?) {
        groupKey = GroupScopedStorage.syncGroupKey(for: groupId)
        restore()
    }

    private mutating func restore() {
        let data = defaults.data(forKey: storageKey)
        let sources = data.flatMap { try? JSONDecoder().decode([String: Source].self, from: $0) } ?? [:]
        entries = sources.mapValues { Entry(source: $0, castID: UUID()) }
    }

    private func key(movieID: UUID, isBacklog: Bool) -> String {
        "\(isBacklog ? "backlog" : "watched"):\(movieID.uuidString)"
    }

    /// Called for every actual list assignment, including cloud/cache adoption.
    /// Cast-only changes rotate publication rights without changing cooldown identity.
    mutating func record(oldList: [Movie], newList: [Movie], isBacklog: Bool) {
        let old = Dictionary(oldList.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let new = Dictionary(newList.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let previousSources = entries.mapValues(\.source)
        let prefix = isBacklog ? "backlog:" : "watched:"
        let newKeys = Set(new.keys.map { key(movieID: $0, isBacklog: isBacklog) })
        for existingKey in Array(entries.keys) where existingKey.hasPrefix(prefix) && !newKeys.contains(existingKey) {
            entries[existingKey] = nil
        }
        for movie in new.values {
            let entryKey = key(movieID: movie.id, isBacklog: isBacklog)
            let previous = entries[entryKey]
            let identityChanged = previous == nil || previous?.source.tmdbID != movie.tmdbId
                || previous?.source.movieGroupID != movie.groupId
            entries[entryKey] = Entry(
                source: Source(id: identityChanged ? UUID() : previous?.source.id ?? UUID(),
                               tmdbID: movie.tmdbId, movieGroupID: movie.groupId),
                castID: identityChanged || old[movie.id]?.cast != movie.cast ? UUID() : previous?.castID ?? UUID()
            )
        }
        let sources = entries.mapValues(\.source)
        if sources != previousSources, let data = try? JSONEncoder().encode(sources) {
            defaults.set(data, forKey: storageKey)
        }
    }

    func sourceID(movieID: UUID, isBacklog: Bool) -> UUID? {
        entries[key(movieID: movieID, isBacklog: isBacklog)]?.source.id
    }

    func castID(movieID: UUID, isBacklog: Bool) -> UUID? {
        entries[key(movieID: movieID, isBacklog: isBacklog)]?.castID
    }
}
