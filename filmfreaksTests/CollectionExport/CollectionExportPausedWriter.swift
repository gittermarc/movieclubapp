#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Hold the first real file just before returning it. Cancellation deliberately
/// does not resume the continuation. Subsequent calls can expose illegal overlap.
actor CollectionExportPausedWriter {
    private var hold: CheckedContinuation<CollectionExportFileError?, Never>?
    private var observers: [CheckedContinuation<Bool, Never>] = []
    private var active = 0
    private(set) var peak = 0
    private(set) var formats: [CollectionExportFormat] = []
    private(set) var cancelledFirst = false

    nonisolated var writer: CollectionExportWriter {
        CollectionExportWriter { document, format, limit in
            try await self.write(document, format: format, limit: limit)
        }
    }

    /// A rejected input finishes its owner task without entering the writer.
    /// Wake the test in that case too, with no delay or polling.
    func waitUntilHeld(or task: Task<Void, Never>) async -> Bool {
        if hold != nil { return true }
        return await withCheckedContinuation { waiter in
            observers.append(waiter)
            Task {
                await task.value
                notify(false)
            }
        }
    }

    func release(failure: CollectionExportFileError? = nil) {
        let resume = hold
        hold = nil
        resume?.resume(returning: failure)
    }

    private func notify(_ held: Bool) {
        let waiting = observers
        observers.removeAll()
        for observer in waiting { observer.resume(returning: held) }
    }

    private func write(
        _ document: CollectionExportDocument, format: CollectionExportFormat, limit: Int
    ) async throws -> CollectionExportFile {
        let first = formats.isEmpty
        formats.append(format)
        active += 1
        peak = max(peak, active)
        defer { active -= 1 }
        let file = try await CollectionExportWriter.standard.encode(document, format, limit)
        if first {
            let failure: CollectionExportFileError? = await withCheckedContinuation { continuation in
                hold = continuation
                notify(true)
            }
            cancelledFirst = Task.isCancelled
            if let failure { throw failure }
        }
        return file
    }
}
#endif
