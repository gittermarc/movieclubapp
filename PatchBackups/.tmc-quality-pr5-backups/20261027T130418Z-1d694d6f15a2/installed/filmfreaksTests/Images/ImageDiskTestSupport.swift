import Foundation
import CryptoKit
import Synchronization
@testable import filmfreaks

nonisolated enum ImageDiskTestSupport {
    static let old = Date(timeIntervalSince1970: 1)
    static let recent = Date(timeIntervalSince1970: 100)

    static func file(for url: URL, in directory: URL) -> URL {
        let key = SHA256.hash(data: Data(url.absoluteString.utf8))
            .map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(key + ".img")
    }

    static func seed(_ file: URL, bytes: Int, date: Date = old) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Data(repeating: 9, count: bytes).write(to: file)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
    }

    static func inventory(_ directory: URL, budget: Int,
                          access: any ImageCacheDiskAccess = LiveImageCacheDiskAccess()) -> ImageCacheDiskInventory {
        ImageCacheDiskInventory(directory: directory, maximumBytes: budget,
                                access: access, now: { recent })
    }
}

/// Failure injection observes actual temporary files. Mutex owns all mutable
/// state; synchronous file access does not cross an actor or require unchecked.
nonisolated final class ImageDiskTestAccess: ImageCacheDiskAccess {
    nonisolated struct State: Sendable {
        var failInventory = false
        var failAllDeletes = false
        var failedWrites: Set<URL> = []
        var failedReads: Set<URL> = []
        var failedProbes: Set<URL> = []
        var failedDeletes: Set<URL> = []
        var inventoryCalls = 0
        var probeCalls = 0
        var writeCalls = 0
        var deleteCalls = 0
    }

    private let state = Mutex(State())
    private let live = LiveImageCacheDiskAccess()

    func configure(_ change: (inout State) -> Void) { state.withLock(change) }
    func snapshot() -> State { state.withLock { $0 } }

    func createDirectory(at directory: URL) throws { try live.createDirectory(at: directory) }

    func inventory(in directory: URL) throws -> [ImageCacheDiskEntry] {
        let fails = state.withLock { value in
            value.inventoryCalls += 1
            return value.failInventory
        }
        if fails { throw CocoaError(.fileReadNoPermission) }
        return try live.inventory(in: directory)
    }

    func entry(at file: URL) throws -> ImageCacheDiskEntry? {
        let fails = state.withLock { value in
            value.probeCalls += 1
            return value.failedProbes.contains(file)
        }
        if fails { throw CocoaError(.fileReadNoPermission) }
        return try live.entry(at: file)
    }

    func read(from file: URL) throws -> Data {
        if state.withLock({ $0.failedReads.contains(file) }) { throw CocoaError(.fileReadNoPermission) }
        return try live.read(from: file)
    }

    func write(_ data: Data, to file: URL) throws {
        let fails = state.withLock { value in
            value.writeCalls += 1
            return value.failedWrites.contains(file)
        }
        if fails { throw CocoaError(.fileWriteNoPermission) }
        try live.write(data, to: file)
    }

    func touch(_ file: URL, at date: Date) throws { try live.touch(file, at: date) }

    func remove(_ file: URL) throws {
        let fails = state.withLock { value in
            value.deleteCalls += 1
            return value.failAllDeletes || value.failedDeletes.contains(file)
        }
        if fails { throw CocoaError(.fileWriteNoPermission) }
        try live.remove(file)
    }
}
