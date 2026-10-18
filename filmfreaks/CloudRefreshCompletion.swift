import Foundation

/// Joins the actual store refresh completion; no timer or network retry is involved.
@MainActor
final class CloudRefreshCompletion {
    private var waiters: [UUID: CheckedContinuation<Bool, Never>] = [:]

    func wait() async -> Bool {
        let id = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                if Task.isCancelled { continuation.resume(returning: false) }
                else { waiters[id] = continuation }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.waiters.removeValue(forKey: id)?.resume(returning: false)
            }
        }
    }

    func finish() {
        let completed = Array(waiters.values)
        waiters.removeAll()
        for continuation in completed { continuation.resume(returning: true) }
    }
}
