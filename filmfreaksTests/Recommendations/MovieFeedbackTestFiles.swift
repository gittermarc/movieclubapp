import Foundation
@testable import filmfreaks

/// One-shot fault injection around actual protected files. Only the disk queue
/// enters the synchronous gate. Fixture setup and assertions remain on MainActor.
nonisolated final class MovieFeedbackTestFiles: PersistenceFileAccess, @unchecked Sendable {
    nonisolated enum Step: Hashable {
        case failRead, failWrite, failAfterWrite, failReadback
        case holdRead, holdAfterWrite
        case failControlRead, failControlWrite, failControlReadback, failRemoval, failAfterRemoval
    }

    private let files = MovieFeedbackFiles()
    private let lock = NSLock()
    private var steps = Set<Step>()
    let gate = TestFileOperationGate()
    let writes = TestEventCounter()

    func arm(_ step: Step) {
        _ = lock.withLock { steps.insert(step) }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        if control(url) {
            if take(.failControlRead) { throw CocoaError(.fileReadNoPermission) }
        } else {
            if take(.failRead) { throw CocoaError(.fileReadNoPermission) }
            if take(.holdRead) { try pause() }
        }
        return try files.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        if control(url) {
            if take(.failControlWrite) { throw CocoaError(.fileWriteNoPermission) }
            try files.writeDataAtomically(data, to: url)
            if take(.failControlReadback) { arm(.failControlRead) }
            return
        }
        if take(.failWrite) { throw CocoaError(.fileWriteNoPermission) }
        try files.writeDataAtomically(data, to: url)
        writes.increment()
        if take(.holdAfterWrite) { try pause() }
        if take(.failReadback) { arm(.failRead) }
        if take(.failAfterWrite) { throw CocoaError(.fileWriteUnknown) }
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        if take(.failRemoval) { throw CocoaError(.fileWriteNoPermission) }
        try files.removeDirectoryIfPresent(at: url)
        if take(.failAfterRemoval) { throw CocoaError(.fileWriteUnknown) }
    }

    private func take(_ step: Step) -> Bool {
        lock.withLock { steps.remove(step) != nil }
    }

    private func pause() throws {
        defer { gate.completed.increment() }
        try gate.hold()
    }

    private func control(_ url: URL) -> Bool {
        url.deletingLastPathComponent().lastPathComponent == "control"
    }
}
