import Foundation

/// Synchronous file boundary used exclusively on the feedback owner's
/// serial queue. Constructing it performs no file access.
nonisolated struct MovieFeedbackArchive: Sendable {
    let root: URL
    let files: any PersistenceFileAccess

    init(root: URL, files: any PersistenceFileAccess = MovieFeedbackFiles()) {
        self.root = root
        self.files = files
    }

    func read(_ scope: MovieFeedbackScope) throws -> MovieFeedbackSnapshot {
        let exists = try validateFile(scope)
        let data: Data?
        do {
            data = try files.readDataIfPresent(at: url(for: scope))
        } catch {
            throw MovieFeedbackError.unavailable
        }
        guard let data else {
            guard !exists else { throw MovieFeedbackError.unavailable }
            return MovieFeedbackSnapshot(entries: [], exists: false)
        }
        return try MovieFeedbackDocument.read(data, for: scope)
    }

    @discardableResult
    func write(_ entries: [MovieFeedbackEntry], for scope: MovieFeedbackScope,
               replacing base: MovieFeedbackSnapshot? = nil,
               authorize: @Sendable () throws -> Void) throws -> MovieFeedbackSnapshot {
        let bytes = try MovieFeedbackDocument(scope: scope, entries: entries).data()
        let current = try read(scope)
        if let base, current != base { throw MovieFeedbackError.unconfirmed }
        let target = url(for: scope)
        try authorize()
        do {
            try files.writeDataAtomically(bytes, to: target)
        } catch {
            // A device can report an error after the atomic replacement.
            // Only a matching read-back resolves the uncertain outcome.
        }
        let confirmed: Data?
        do {
            _ = try validateFile(scope)
            confirmed = try files.readDataIfPresent(at: target)
        } catch {
            throw MovieFeedbackError.unconfirmed
        }
        guard confirmed == bytes else { throw MovieFeedbackError.unconfirmed }
        return MovieFeedbackSnapshot(entries: entries, exists: true)
    }

    /// Access markers deliberately remain outside the removed subtree.
    func removeGroup(_ groupID: String?) throws {
        guard try validateGroup(groupID) else { return }
        do {
            try files.removeDirectoryIfPresent(at: groupDirectory(groupID))
        } catch {
            guard try !validateGroup(groupID) else { throw MovieFeedbackError.unavailable }
            return
        }
        guard try !validateGroup(groupID) else { throw MovieFeedbackError.unconfirmed }
    }
}
