import Foundation
@testable import filmfreaks

@MainActor
final class PersonPopularityTestClock {
    var date = Date(timeIntervalSince1970: 1_000_000_000)
    func advance(_ seconds: TimeInterval) { date.addTimeInterval(seconds) }
}

@MainActor
final class PersonPopularityTestMetrics {
    var publications = 0
    var persists = 0
}

nonisolated enum PersonPopularityTestError: Error { case offline }

actor PersonPopularityTestTransport {
    nonisolated enum Response: Sendable { case value(Double), failure }
    var response: Response
    private(set) var calls: [Int] = []

    init(_ response: Response = .value(9)) { self.response = response }
    func setResponse(_ response: Response) { self.response = response }
    func fetch(_ id: Int) throws -> Double {
        calls.append(id)
        switch response {
        case .value(let value): return value
        case .failure: throw PersonPopularityTestError.offline
        }
    }
}

actor PersonPopularityHeldTransport {
    private nonisolated struct Gate {
        let count: Int
        let continuation: CheckedContinuation<Void, Never>
    }
    private var continuations: [Int: CheckedContinuation<Double, any Error>] = [:]
    private var gates: [Gate] = []
    private(set) var calls: [Int] = []
    private(set) var peak = 0
    private(set) var active = 0
    private(set) var cancelledFetchIDs: [Int] = []

    func fetch(_ id: Int) async throws -> Double {
        let value = try await withCheckedThrowingContinuation { continuation in
            continuations[id] = continuation
            calls.append(id)
            active += 1
            peak = max(peak, active)
            let ready = gates.filter { calls.count >= $0.count }
            gates.removeAll { calls.count >= $0.count }
            for gate in ready { gate.continuation.resume() }
        }
        if Task.isCancelled { cancelledFetchIDs.append(id) }
        return value
    }

    func waitUntilCalls(_ count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { gates.append(Gate(count: count, continuation: $0)) }
    }

    func finish(_ id: Int, value: Double = 9) {
        guard let continuation = continuations.removeValue(forKey: id) else { return }
        active -= 1
        continuation.resume(returning: value)
    }

    func fail(_ id: Int) {
        guard let continuation = continuations.removeValue(forKey: id) else { return }
        active -= 1
        continuation.resume(throwing: PersonPopularityTestError.offline)
    }
}

@MainActor
enum PersonPopularityTestSupport {
    static let successTTL: TimeInterval = 30 * 24 * 60 * 60
    static let failureTTL: TimeInterval = 6 * 60 * 60
    static let key = "FilmFreaks.personPopularity.v1"

    static func store(_ suite: TestUserDefaultsSuite, clock: PersonPopularityTestClock,
                      transport: PersonPopularityTestTransport) -> PersonPopularityStore {
        PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                              fetch: { try await transport.fetch($0) })
    }
}
