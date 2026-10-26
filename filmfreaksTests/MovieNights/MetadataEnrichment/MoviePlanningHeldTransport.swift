import Foundation
@testable import filmfreaks

actor MoviePlanningHeldTransport {
    enum Endpoint: Hashable, Sendable { case facts(Int), providers(Int, String) }
    private(set) var calls: [Endpoint] = []
    private(set) var maximumActive = 0
    private var active = 0
    private var pending: [CheckedContinuation<Void, Never>] = []
    private var callWaiters: [(Int, CheckedContinuation<Void, Never>)] = []
    private var released = false

    func facts(_ id: Int) async -> MoviePlanningFacts {
        await enter(.facts(id))
        return .init(movieID: id, genreIDs: [18], runtimeMinutes: 110)
    }

    func providers(_ id: Int, _ region: String) async -> TMDbWatchProvidersCountry? {
        await enter(.providers(id, region))
        return nil
    }

    func waitForCalls(_ count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { callWaiters.append((count, $0)) }
    }

    func releaseAll() {
        released = true
        let continuations = pending
        pending = []
        for continuation in continuations { continuation.resume() }
    }

    private func enter(_ endpoint: Endpoint) async {
        calls.append(endpoint)
        active += 1
        maximumActive = max(maximumActive, active)
        let ready = callWaiters.filter { calls.count >= $0.0 }
        callWaiters.removeAll { calls.count >= $0.0 }
        for (_, continuation) in ready { continuation.resume() }
        if !released {
            // Deliberately ignores cancellation: the scheduler must keep the
            // actual unfinished request's permit until this gate is released.
            await withCheckedContinuation { pending.append($0) }
        }
        active -= 1
    }
}
