import Foundation

/// One active computation and one replaceable request in this opening only.
/// A writer that is slow to observe cancellation cannot overlap its successor.
@MainActor
final class CollectionExportQueue {
    typealias Outcome = Result<CollectionExportPrepared?, any Error>
    private typealias Worker = Task<CollectionExportPrepared?, any Error>
    private struct Submission {
        let operation: @Sendable () async throws -> CollectionExportPrepared?
        let finish: @MainActor (Outcome) -> Void
    }

    private var pending: Submission?
    private var active: Worker?
    private(set) var task: Task<Void, Never>?

    func submit(
        operation: @escaping @Sendable () async throws -> CollectionExportPrepared?,
        finish: @escaping @MainActor (Outcome) -> Void
    ) {
        pending = Submission(operation: operation, finish: finish)
        guard task == nil else { return }
        task = Task { @MainActor [weak self] in
            while !Task.isCancelled, let (worker, complete) = self?.startNext() {
                let result = await withTaskCancellationHandler {
                    await worker.result
                } onCancel: {
                    worker.cancel()
                }
                self?.active = nil
                if !Task.isCancelled { complete(result) }
            }
            self?.task = nil
        }
    }

    private func startNext() -> (Worker, @MainActor (Outcome) -> Void)? {
        guard let submission = pending else { return nil }
        pending = nil
        let operation = submission.operation
        let worker = Task.detached(priority: .userInitiated) { try await operation() }
        active = worker
        return (worker, submission.finish)
    }

    func cancel() {
        pending = nil
        active?.cancel()
    }

    func close() {
        cancel()
        task?.cancel()
        task = nil
        active = nil
    }

    deinit { task?.cancel() }
}
