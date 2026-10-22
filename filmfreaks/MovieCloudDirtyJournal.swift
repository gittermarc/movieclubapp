//
//  MovieCloudDirtyJournal.swift
//  filmfreaks
//
//  Durable, group-scoped journal for pending Movie CloudKit writes.
//

import Foundation

enum MovieCloudDirtyJournalOperation: String, Codable, Equatable {
    case save
    case delete
}

struct MovieCloudDirtyJournalEntry: Codable, Equatable, Identifiable {
    let movieId: UUID
    let operation: MovieCloudDirtyJournalOperation
    let token: UUID
    let updatedAt: Date
    let isBacklog: Bool?
    let movie: Movie?

    var id: UUID { movieId }
}

final class MovieCloudDirtyJournal {
    static let shared = MovieCloudDirtyJournal(
        rootURL: GroupScopedStorage.applicationSupportRootURL()
    )

    private let rootURL: URL
    private let fileManager: FileManager
    private let fileAccess: any PersistenceFileAccess
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var errorsByGroup: [String: String] = [:]

    init(rootURL: URL, fileManager: FileManager = .default,
         fileAccess: any PersistenceFileAccess = AtomicPersistenceFileAccess()) {
        self.rootURL = rootURL
        self.fileManager = fileManager
        self.fileAccess = fileAccess

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        self.decoder = decoder
    }

    func entries(groupId: String?) -> [MovieCloudDirtyJournalEntry] {
        do { return try entriesStrict(groupId: groupId) }
        catch { remember(error, groupId: groupId); return [] }
    }

    /// A damaged journal is an error, never an empty retry queue. Callers which
    /// read before changing a cache or sending a batch must use this operation.
    func entriesStrict(groupId: String?) throws -> [MovieCloudDirtyJournalEntry] {
        let url = journalURL(groupId: groupId)
        do {
            guard let data = try fileAccess.readDataIfPresent(at: url) else {
                errorsByGroup.removeValue(forKey: GroupScopedStorage.syncGroupKey(for: groupId))
                return []
            }
            let decoded = try decoder.decode([MovieCloudDirtyJournalEntry].self, from: data)
            try validate(decoded, groupId: groupId)
            errorsByGroup.removeValue(forKey: GroupScopedStorage.syncGroupKey(for: groupId))
            return decoded.sorted { $0.updatedAt < $1.updatedAt }
        } catch {
            remember(error, groupId: groupId)
            throw error
        }
    }

    func lastError(groupId: String?) -> String? {
        errorsByGroup[GroupScopedStorage.syncGroupKey(for: groupId)]
    }

    /// One array mutation is one journal transaction. Encoding and the atomic
    /// replacement must succeed before any part of the diff is accepted.
    func recordChanges(
        saves: [(Movie, Bool)], deleteIDs: [UUID], groupId: String?
    ) throws -> [MovieCloudDirtyJournalEntry] {
        do {
            var current = try entriesStrict(groupId: groupId)
            let now = Date()
            let changes = deleteIDs.map {
                MovieCloudDirtyJournalEntry(movieId: $0, operation: .delete, token: UUID(), updatedAt: now, isBacklog: nil, movie: nil)
            } + saves.map {
                MovieCloudDirtyJournalEntry(movieId: $0.0.id, operation: .save, token: UUID(), updatedAt: now, isBacklog: $0.1, movie: $0.0)
            }
            try validate(changes, groupId: groupId)
            guard !changes.isEmpty else { return [] }
            let changedIDs = Set(changes.map(\.movieId))
            current.removeAll { changedIDs.contains($0.movieId) }
            current.append(contentsOf: changes)
            try write(current.sorted { $0.updatedAt < $1.updatedAt }, groupId: groupId)
            return changes
        } catch {
            remember(error, groupId: groupId)
            throw error
        }
    }

    @discardableResult
    func recordSave(
        movie: Movie,
        isBacklog: Bool,
        groupId: String?,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieCloudDirtyJournalEntry {
        let entry = MovieCloudDirtyJournalEntry(
            movieId: movie.id,
            operation: .save,
            token: token,
            updatedAt: updatedAt,
            isBacklog: isBacklog,
            movie: movie
        )

        do { try upsert(entry, groupId: groupId) }
        catch { remember(error, groupId: groupId) }
        return entry
    }

    @discardableResult
    func recordSaveStrict(movie: Movie, isBacklog: Bool, groupId: String?, token: UUID = UUID()) throws -> MovieCloudDirtyJournalEntry {
        let entry = MovieCloudDirtyJournalEntry(
            movieId: movie.id, operation: .save, token: token, updatedAt: Date(),
            isBacklog: isBacklog, movie: movie
        )
        try upsert(entry, groupId: groupId)
        return entry
    }

    /// The completion workflow needs a confirmed save, including local-only
    /// crash recovery before either of the two list cache files is replaced.
    func recordSaveConfirmed(movie: Movie, isBacklog: Bool, groupId: String?, token: UUID) throws {
        let entry = try recordSaveStrict(movie: movie, isBacklog: isBacklog, groupId: groupId, token: token)
        guard try entriesStrict(groupId: groupId).first(where: { $0.movieId == movie.id }) == entry else {
            throw MovieNightCompletionWorkflowError.verification
        }
    }

    @discardableResult
    func recordDelete(
        movieID: UUID,
        groupId: String?,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieCloudDirtyJournalEntry {
        let entry = MovieCloudDirtyJournalEntry(
            movieId: movieID,
            operation: .delete,
            token: token,
            updatedAt: updatedAt,
            isBacklog: nil,
            movie: nil
        )

        do { try upsert(entry, groupId: groupId) }
        catch { remember(error, groupId: groupId) }
        return entry
    }

    @discardableResult
    func recordDeleteStrict(movieID: UUID, groupId: String?, token: UUID = UUID()) throws -> MovieCloudDirtyJournalEntry {
        let entry = MovieCloudDirtyJournalEntry(
            movieId: movieID, operation: .delete, token: token, updatedAt: Date(),
            isBacklog: nil, movie: nil
        )
        try upsert(entry, groupId: groupId)
        return entry
    }

    func remove(movieID: UUID, matchingToken token: UUID, groupId: String?) {
        do { try removeStrict(movieID: movieID, matchingToken: token, groupId: groupId) }
        catch { remember(error, groupId: groupId) }
    }

    func removeStrict(movieID: UUID, matchingToken token: UUID, groupId: String?) throws {
        let filtered = try entriesStrict(groupId: groupId).filter { entry in
            !(entry.movieId == movieID && entry.token == token)
        }
        try write(filtered, groupId: groupId)
    }

    func removeAll(groupId: String?) {
        do {
            _ = try entriesStrict(groupId: groupId)
            try write([], groupId: groupId)
        } catch { remember(error, groupId: groupId) }
    }
}

private extension MovieCloudDirtyJournal {
    func validate(_ entries: [MovieCloudDirtyJournalEntry], groupId: String?) throws {
        guard Set(entries.map(\.movieId)).count == entries.count,
              entries.allSatisfy({ entry in
                  entry.updatedAt.timeIntervalSinceReferenceDate.isFinite
                      && (entry.movie == nil || entry.movie?.id == entry.movieId)
                      && (entry.movie?.groupId == nil || GroupScopedStorage.syncGroupKey(for: entry.movie?.groupId) == GroupScopedStorage.syncGroupKey(for: groupId))
              }) else {
            throw NSError(domain: "MovieCloudDirtyJournal", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Das Filmjournal enthält widersprüchliche oder ungültige Einträge. Die ursprüngliche Datei bleibt erhalten."
            ])
        }
    }

    func journalURL(groupId: String?) -> URL {
        GroupScopedStorage.movieCloudDirtyJournalURL(root: rootURL, groupId: groupId)
    }

    func remember(_ error: Error, groupId: String?) {
        errorsByGroup[GroupScopedStorage.syncGroupKey(for: groupId)] = error.localizedDescription
    }

    func upsert(_ entry: MovieCloudDirtyJournalEntry, groupId: String?) throws {
        try validate([entry], groupId: groupId)
        var current = try entriesStrict(groupId: groupId).filter { $0.movieId != entry.movieId }
        current.append(entry)
        try write(current.sorted { $0.updatedAt < $1.updatedAt }, groupId: groupId)
    }

    func write(_ entries: [MovieCloudDirtyJournalEntry], groupId: String?) throws {
        let url = journalURL(groupId: groupId)

        do {
            try fileManager.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            if entries.isEmpty {
                try fileAccess.removeDirectoryIfPresent(at: url)
                return
            }

            let data = try encoder.encode(entries)
            try fileAccess.writeDataAtomically(data, to: url)
        } catch {
            remember(error, groupId: groupId)
            throw error
        }
    }
}
