import Foundation
@testable import filmfreaks

nonisolated final class CompletionFaultFiles: @unchecked Sendable {
    nonisolated enum Failure: Error { case read, write }
    nonisolated enum Mode: Equatable { case normal, failReads, failWrites, corruptWrites }
    private let lock = NSLock()
    private var contents: [URL: Data] = [:]
    private var mode: Mode = .normal

    func setMode(_ value: Mode) {
        lock.lock(); defer { lock.unlock() }
        mode = value
    }

    func bytes(_ url: URL) -> Data? {
        lock.lock(); defer { lock.unlock() }
        return contents[url]
    }

    var access: MovieNightFileAccess {
        .init(read: { [self] url in
            lock.lock(); defer { lock.unlock() }
            if mode == .failReads { throw Failure.read }
            return contents[url]
        }, write: { [self] data, url in
            lock.lock(); defer { lock.unlock() }
            if mode == .failWrites { throw Failure.write }
            contents[url] = mode == .corruptWrites ? Data("corrupt".utf8) : data
        })
    }
}
