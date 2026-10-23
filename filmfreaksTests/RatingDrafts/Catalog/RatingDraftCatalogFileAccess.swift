import Foundation
@testable import filmfreaks

/// Captures bytes before the gate so the continuation can deliver an old read.
nonisolated final class RatingDraftCatalogFileAccess: RatingDraftFileAccess, @unchecked Sendable {
    nonisolated enum Failure: Error { case read, write, remove }
    let readGate = TestFileOperationGate()
    let removeGate = TestFileOperationGate()
    private let base = AtomicRatingDraftFileAccess()
    private let lock = NSLock()
    private var readURLs: [URL] = []
    private var writeCount = 0
    private var removeCount = 0
    private var touchedMain = false
    private var heldReadURL: URL?
    private var heldRemove = false
    private var failedReads: Set<URL> = []
    private var failedWrite = false
    private var failedRemove = false

    var reads: [URL] { lock.withLock { readURLs } }
    var writes: Int { lock.withLock { writeCount } }
    var removes: Int { lock.withLock { removeCount } }
    var performedOperationOnMainThread: Bool { lock.withLock { touchedMain } }
    var failWrites: Bool {
        get { lock.withLock { failedWrite } }
        set { lock.withLock { failedWrite = newValue } }
    }
    var failRemoves: Bool {
        get { lock.withLock { failedRemove } }
        set { lock.withLock { failedRemove = newValue } }
    }

    func holdRead(at url: URL) { lock.withLock { heldReadURL = url } }
    func holdNextRemove() { lock.withLock { heldRemove = true } }
    func failRead(at url: URL, enabled: Bool) {
        lock.withLock {
            if enabled { _ = failedReads.insert(url) } else { _ = failedReads.remove(url) }
        }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        let (hold, fail) = lock.withLock { () -> (Bool, Bool) in
            touchedMain = touchedMain || Thread.isMainThread
            readURLs.append(url)
            let hold = heldReadURL == url
            if hold { heldReadURL = nil }
            return (hold, failedReads.contains(url))
        }
        let bytes = try base.readDataIfPresent(at: url)
        if hold { try readGate.hold() }
        if fail { throw Failure.read }
        return bytes
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        let fail = lock.withLock { () -> Bool in
            touchedMain = touchedMain || Thread.isMainThread
            writeCount += 1
            return failedWrite
        }
        if fail { throw Failure.write }
        try base.writeDataAtomically(data, to: url)
    }

    func removeFileIfPresent(at url: URL) throws {
        let (hold, fail) = lock.withLock { () -> (Bool, Bool) in
            touchedMain = touchedMain || Thread.isMainThread
            removeCount += 1
            let hold = heldRemove
            heldRemove = false
            return (hold, failedRemove)
        }
        if hold { try removeGate.hold() }
        if fail { throw Failure.remove }
        try base.removeFileIfPresent(at: url)
    }
}
