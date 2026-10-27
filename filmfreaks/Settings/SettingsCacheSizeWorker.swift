import Dispatch
import Foundation
import Synchronization

/// A real serial IO queue, independent of the calling task's actor/executor.
nonisolated final class SettingsCacheSizeWorker: Sendable {
    private let queue = DispatchQueue(label: "filmfreaks.settings-cache-size", qos: .utility)
    private let read: @Sendable () -> SettingsCacheMeasurement

    init(cachesDirectory: URL? = SettingsCacheSizeCalculator.defaultCachesDirectory) {
        self.read = { SettingsCacheSizeCalculator(cachesDirectory: cachesDirectory).measure() }
    }

    init(read: @escaping @Sendable () -> SettingsCacheMeasurement) {
        self.read = read
    }

    func measure() async -> SettingsCacheMeasurement? {
        let cancellation = SettingsCacheReadCancellation()
        let read = self.read
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                queue.async {
                    guard !cancellation.isCancelled else {
                        continuation.resume(returning: nil)
                        return
                    }
                    let measurement = read()
                    continuation.resume(returning: cancellation.isCancelled ? nil : measurement)
                }
            }
        } onCancel: {
            cancellation.cancel()
        }
    }
}

private nonisolated final class SettingsCacheReadCancellation: Sendable {
    private let cancelled = Mutex(false)

    var isCancelled: Bool { cancelled.withLock { $0 } }

    func cancel() { cancelled.withLock { $0 = true } }
}
