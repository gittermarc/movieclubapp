import Foundation

nonisolated enum MovieFeedbackOperation: Equatable, Sendable {
    case load
    case hide(MovieFeedbackEntry)
    case undo(MovieFeedbackEntry)
}

/// One-way permission for exactly one profile activation. Never hold the
/// lock across I/O or make the publishing thread wait for a disk operation.
nonisolated final class MovieFeedbackLease: @unchecked Sendable {
    private let lock = NSLock()
    private var valid = true

    var isValid: Bool { lock.withLock { valid } }

    func invalidate() {
        lock.withLock { valid = false }
    }

    func check() throws {
        guard isValid else { throw MovieFeedbackError.retired }
    }
}

/// All instances use the same transaction boundary, including maintenance,
/// a replacement owner and an old window still finishing an operation.
nonisolated struct MovieFeedbackDisk: Sendable {
    private static let lane = DispatchQueue(label: "filmfreaks.movie-feedback", qos: .utility)
    let archive: MovieFeedbackArchive
    let allowsAccess: @Sendable () -> Bool

    init(root: URL, files: any PersistenceFileAccess = MovieFeedbackFiles(),
         allowsAccess: @escaping @Sendable () -> Bool = { true }) {
        archive = MovieFeedbackArchive(root: root, files: files)
        self.allowsAccess = allowsAccess
    }

    func perform(_ operation: MovieFeedbackOperation, scope: MovieFeedbackScope,
                 lease: MovieFeedbackLease) async throws -> MovieFeedbackSnapshot {
        try await transaction { [self] in
            try lease.check()
            try checkAccess(scope)
            let base = try archive.read(scope)
            try lease.check()
            var entries = base.entries
            switch operation {
            case .load:
                return base
            case .hide(let entry):
                guard entry.movieID > 0 else { throw MovieFeedbackError.invalidEntry }
                if entries.contains(where: { $0.movieID == entry.movieID }) { return base }
                entries.append(entry)
            case .undo(let entry):
                guard entry.movieID > 0 else { throw MovieFeedbackError.invalidEntry }
                guard let index = entries.firstIndex(where: { $0.movieID == entry.movieID }) else {
                    // Also resolves a retry after the last removal was committed.
                    return base
                }
                guard entries[index].changeID == entry.changeID else { throw MovieFeedbackError.staleUndo }
                entries.remove(at: index)
            }
            return try archive.write(entries, for: scope, replacing: base) {
                try self.checkAccess(scope)
                try lease.check()
            }
        }
    }

    private func checkAccess(_ scope: MovieFeedbackScope) throws {
        guard allowsAccess() else { throw MovieFeedbackError.unavailable }
        if let id = scope.groupID, try archive.phase(for: id) != nil {
            throw MovieFeedbackError.blocked
        }
    }

    func transaction<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { (reply: CheckedContinuation<T, any Error>) in
            Self.lane.async { [self] in
                do {
                    guard allowsAccess() else { throw MovieFeedbackError.unavailable }
                    reply.resume(returning: try operation())
                } catch {
                    reply.resume(throwing: (error as? MovieFeedbackError) ?? .unavailable)
                }
            }
        }
    }
}
