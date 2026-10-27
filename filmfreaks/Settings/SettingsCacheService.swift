import Foundation

/// Shared admission and invalidation for Settings cache actions in every window.
/// All file work is injected; this owner never enumerates a directory itself.
@MainActor
final class SettingsCacheService {
    typealias Read = @Sendable () async -> SettingsCacheMeasurement?
    typealias Clear = @MainActor @Sendable () async -> Void

    struct Request {
        let id: UUID
        let generation: UUID
        let task: Task<SettingsCacheMeasurement?, Never>
    }

    private(set) var generation = UUID()
    private(set) var isClearing = false
    private var observers: [UUID: @MainActor (Bool) -> Void] = [:]
    private let read: Read
    private let clear: Clear
    private var flight: Request?

    init(read: @escaping Read, clear: @escaping Clear) {
        self.read = read
        self.clear = clear
    }

    func observe(_ change: @escaping @MainActor (Bool) -> Void) -> UUID {
        let id = UUID()
        observers[id] = change
        return id
    }

    func stopObserving(_ id: UUID) {
        observers[id] = nil
        // Reopening after the final surface left starts a fresh measurement.
        // Leaving one of several surfaces never cancels their shared work.
        if observers.isEmpty { invalidateMeasurement() }
    }

    func measure() async -> SettingsCacheMeasurement? {
        guard let request = beginMeasurement() else { return nil }
        return await result(for: request)
    }

    /// Acquire sharing rights before suspending or scheduling a view consumer.
    func beginMeasurement() -> Request? {
        guard !isClearing, !Task.isCancelled else { return nil }
        if let flight { return flight }
        let read = read
        let request = Request(id: UUID(), generation: generation, task: Task { await read() })
        flight = request
        return request
    }

    func result(for request: Request) async -> SettingsCacheMeasurement? {
        let result = await request.task.value
        // An obsolete completion must not remove the next generation's flight.
        if flight?.id == request.id { flight = nil }
        guard !Task.isCancelled, generation == request.generation, !isClearing else { return nil }
        return result
    }

    /// Admission is synchronous, including cross-window invalidation and tap lock.
    @discardableResult
    func startClear() -> Bool {
        guard !isClearing else { return false }
        isClearing = true
        invalidateMeasurement()
        notify(didClear: false)
        // Owned by the service, so leaving the initiating view cannot stop midway.
        Task { [self] in
            await clear()
            isClearing = false
            invalidateMeasurement()
            notify(didClear: true)
        }
        return true
    }

    private func invalidateMeasurement() {
        generation = UUID()
        flight?.task.cancel()
        flight = nil
    }

    private func notify(didClear: Bool) {
        for observer in Array(observers.values) { observer(didClear) }
    }
}
