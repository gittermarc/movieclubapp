import Foundation

extension AppWindowRatingHandoffs {
    /// Run the synchronous local mutation IN the registry's final callback. A
    /// host opened while another window closes must join before that callback;
    /// there is no await gap between the last check and the actual mutation.
    func performMovieNightCompletionStep<Value: Sendable>(
        _ operation: @escaping @MainActor () throws -> Value
    ) async throws -> Value {
        let id = UUID()
        return try await withTaskCancellationHandler(operation: {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Value, Error>) in
                request({
                    do { continuation.resume(returning: try operation()) }
                    catch { continuation.resume(throwing: error) }
                }, onCancel: {
                    continuation.resume(throwing: MovieNightCompletionWorkflowError.checkpointInterrupted)
                }, id: id)
            }
        }, onCancel: { [weak self] in
            Task { @MainActor [weak self] in self?.cancel(id: id) }
        })
    }

    /// Uses the exact existing cross-window close / checkpoint / didDismiss
    /// protocol. A failed checkpoint stays paused in the same editor until its
    /// existing Retry / Cancel action. Disappearance never bypasses that failure.
    func secureForMovieNightCompletion() async -> Bool {
        let id = UUID()
        return await withTaskCancellationHandler(operation: {
            guard !Task.isCancelled else { return false }
            return await withCheckedContinuation { continuation in
                request({ continuation.resume(returning: true) },
                    onCancel: { continuation.resume(returning: false) }, id: id)
            }
        }, onCancel: { [weak self] in
            Task { @MainActor [weak self] in self?.cancel(id: id) }
        })
    }
}
