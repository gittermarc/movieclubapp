import Foundation
@testable import filmfreaks

nonisolated enum RatingDraftStorageTestFixtures {
    static let date = Date(timeIntervalSince1970: 1_800_000_000)

    static func key(groupId: String? = "group-a", movieId: UUID = UUID(), reviewerId: UUID = UUID()) -> RatingDraftKey {
        RatingDraftKey(groupId: groupId, movieId: movieId, reviewerId: reviewerId)
    }

    static func draft(key: RatingDraftKey, comment: String = "Mein Entwurf") -> RatingDraft {
        RatingDraft(
            key: key,
            content: RatingDraftContent(scores: [.action: 3, .humor: 0], fazitScore: 8, comment: comment),
            updatedAt: date,
            baseline: Rating(reviewerId: key.reviewerId, reviewerName: "Marc", scores: [.action: 1], comment: "Abgegeben")
        )
    }
}

nonisolated final class RatingDraftTestFileAccess: RatingDraftFileAccess, @unchecked Sendable {
    nonisolated enum Failure: Error { case write, remove }
    let started = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    let completed = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private let base = AtomicRatingDraftFileAccess()
    private var failingWrites = false
    private var failingRemoves = false
    private var pauseWrite = false
    private var pauseRemove = false
    private var writeCount = 0
    private var mainThreadOperation = false

    var failWrites: Bool {
        get { lock.withLock { failingWrites } }
        set { lock.withLock { failingWrites = newValue } }
    }
    var failRemoves: Bool {
        get { lock.withLock { failingRemoves } }
        set { lock.withLock { failingRemoves = newValue } }
    }
    var pauseNextWrite: Bool {
        get { lock.withLock { pauseWrite } }
        set { lock.withLock { pauseWrite = newValue } }
    }
    var pauseNextRemove: Bool {
        get { lock.withLock { pauseRemove } }
        set { lock.withLock { pauseRemove = newValue } }
    }
    var writes: Int { lock.withLock { writeCount } }
    var performedOperationOnMainThread: Bool { lock.withLock { mainThreadOperation } }

    func readDataIfPresent(at url: URL) throws -> Data? {
        recordThread()
        return try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        recordThread()
        let shouldPause = lock.withLock { () -> Bool in
            let result = pauseWrite
            pauseWrite = false
            return result
        }
        if shouldPause { try waitForRelease() }
        if failWrites { throw Failure.write }
        try base.writeDataAtomically(data, to: url)
        lock.withLock { writeCount += 1 }
        completed.signal()
    }

    func removeFileIfPresent(at url: URL) throws {
        recordThread()
        let shouldPause = lock.withLock { () -> Bool in
            let result = pauseRemove
            pauseRemove = false
            return result
        }
        if shouldPause { try waitForRelease() }
        if failRemoves { throw Failure.remove }
        try base.removeFileIfPresent(at: url)
    }

    private func waitForRelease() throws {
        started.signal()
        guard release.wait(timeout: .now() + 2) == .success else { throw CancellationError() }
    }

    private func recordThread() {
        if Thread.isMainThread { lock.withLock { mainThreadOperation = true } }
    }
}
