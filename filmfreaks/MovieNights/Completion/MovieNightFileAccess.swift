import Foundation

/// Synchronous operations keep the persistence actor's read/merge/commit turn
/// non-reentrant. Fakes can fail reads, writes or read-back verification.
nonisolated struct MovieNightFileAccess: Sendable {
    let read: @Sendable (URL) throws -> Data?
    let write: @Sendable (Data, URL) throws -> Void

    static let local = Self(read: { url in
        do { return try Data(contentsOf: url) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return nil }
    }, write: { data, url in
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    })
}
