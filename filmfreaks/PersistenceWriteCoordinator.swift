import Foundation
import os

/// Every disk operation is serialized on `queue`. Deferred encoding uses immutable
/// Sendable snapshots; no mutable actor state escapes to the writer.
/// An immediate checkpoint drains an executing old write and invalidates queued ones.
nonisolated final class PersistenceWriteCoordinator: @unchecked Sendable {
    private nonisolated struct PendingWrite {
        let id: UUID
        let encode: @Sendable () throws -> Data
        let work: DispatchWorkItem
    }

    private let queue = DispatchQueue(label: "filmfreaks.persistence", qos: .utility)
    private let fileAccess: any PersistenceFileAccess
    private let log = Logger(subsystem: "filmfreaks", category: "Persistence")
    private var pending: [URL: PendingWrite] = [:]

    init(fileAccess: any PersistenceFileAccess) {
        self.fileAccess = fileAccess
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try queue.sync { try fileAccess.readDataIfPresent(at: url) }
    }

    /// A strict read is the baseline for a subsequent durable read-modify-write.
    /// Drain a newer deferred snapshot first so that checkpoint cannot overwrite it.
    func readLatestDataIfPresent(at url: URL) throws -> Data? {
        try queue.sync {
            if let snapshot = pending[url] {
                try fileAccess.writeDataAtomically(snapshot.encode(), to: url)
                pending.removeValue(forKey: url)
                snapshot.work.cancel()
            }
            return try fileAccess.readDataIfPresent(at: url)
        }
    }

    func writeImmediately(_ data: Data, to url: URL) throws {
        try queue.sync {
            try fileAccess.writeDataAtomically(data, to: url)
            pending.removeValue(forKey: url)?.work.cancel()
        }
    }

    func schedule(_ encode: @escaping @Sendable () throws -> Data, to url: URL, after delay: TimeInterval) throws {
        guard delay > 0 else {
            try writeImmediately(encode(), to: url)
            return
        }
        queue.sync {
            pending.removeValue(forKey: url)?.work.cancel()
            let id = UUID()
            let work = DispatchWorkItem { [weak self] in
                self?.performPending(at: url, matching: id)
            }
            pending[url] = PendingWrite(id: id, encode: encode, work: work)
            queue.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    func deleteDirectory(_ directory: URL) throws {
        try queue.sync {
            let prefix = directory.path + "/"
            for url in pending.keys.filter({ $0.path.hasPrefix(prefix) }) {
                pending.removeValue(forKey: url)?.work.cancel()
            }
            try fileAccess.removeDirectoryIfPresent(at: directory)
        }
    }

    func flushPendingWrites() {
        queue.sync {
            let snapshots = pending
            for (url, snapshot) in snapshots {
                snapshot.work.cancel()
                performPending(at: url, matching: snapshot.id)
            }
        }
    }

    /// Runs exclusively on the serial queue, including the test-only drain.
    private func performPending(at url: URL, matching id: UUID) {
        guard let snapshot = pending[url], snapshot.id == id else { return }
        pending.removeValue(forKey: url)
        do {
            try fileAccess.writeDataAtomically(snapshot.encode(), to: url)
        } catch {
            log.error("Debounced write failed: \(url.lastPathComponent, privacy: .public) – \(error.localizedDescription, privacy: .public)")
        }
    }
}
