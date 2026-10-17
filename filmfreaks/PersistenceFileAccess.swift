import Foundation

/// Injectable disk boundary shared by deferred and durable cache writes.
nonisolated protocol PersistenceFileAccess: Sendable {
    func readDataIfPresent(at url: URL) throws -> Data?
    func writeDataAtomically(_ data: Data, to url: URL) throws
    func removeDirectoryIfPresent(at url: URL) throws
}

nonisolated struct AtomicPersistenceFileAccess: PersistenceFileAccess {
    func readDataIfPresent(at url: URL) throws -> Data? {
        do {
            return try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        }
    }
}
