import Foundation
import Testing
@testable import filmfreaks

/// Every publication is released explicitly. A connection gate can deliberately
/// ignore cancellation to exercise a late older task's deferred cleanup.
@MainActor
final class MovieDiscoveryProgressTestSource {
    struct Call {
        let request: MovieDiscoveryRequest
        let kind: MovieDiscoveryShelfKind
        let force: Bool
        let continuation: AsyncStream<MovieDiscoveryShelfEvent>.Continuation
    }

    let kinds: [MovieDiscoveryShelfKind]
    var calls: [Call] = []
    var gates: [Int: SnapshotBuildTestGate] = [:]
    var terminated: Set<Int> = []

    init(kinds: [MovieDiscoveryShelfKind] = [.trending, .popular]) { self.kinds = kinds }

    var client: MovieDiscoveryClient {
        MovieDiscoveryClient(kinds: kinds) { request, kinds, force in
            await self.events(request: request, kind: kinds[0], force: force)
        }
    }

    private func events(request: MovieDiscoveryRequest, kind: MovieDiscoveryShelfKind,
                        force: Bool) async -> AsyncStream<MovieDiscoveryShelfEvent> {
        let pair = AsyncStream<MovieDiscoveryShelfEvent>.makeStream()
        let index = calls.count
        calls.append(Call(request: request, kind: kind, force: force, continuation: pair.continuation))
        pair.continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.terminated.insert(index)
            }
        }
        if let gate = gates[index] { await gate.wait() }
        return pair.stream
    }

    func send(_ event: MovieDiscoveryShelfEvent, call: Int, finish: Bool = false) {
        calls[call].continuation.yield(event)
        if finish { calls[call].continuation.finish() }
    }

    func finishAll() {
        for gate in gates.values { gate.release() }
        for call in calls { call.continuation.finish() }
    }
}

@MainActor
enum MovieDiscoveryProgressTestSupport {
    nonisolated static let date = Date(timeIntervalSince1970: 1_700_000_000)

    static func model(_ source: MovieDiscoveryProgressTestSource,
                      now: @escaping () -> Date = { date }) -> MovieSearchViewModel {
        MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in MovieSearchLifecycleTestSupport.response(id: 50) },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: source.client, now: now))
    }

    static func load(_ model: MovieSearchViewModel, force: Bool = false,
                     kind: MovieDiscoveryShelfKind? = nil, focused: Bool = false,
                     region: String = "DE", providers: Set<Int> = []) async {
        await model.loadDiscoveryIfNeeded(query: model.query, isSearchFieldFocused: focused,
            localWatchedKeys: [], localBacklogKeys: [], regionCode: region,
            preferredProviderIDs: providers, force: force, kind: kind)
    }

    static func value(_ kind: MovieDiscoveryShelfKind, id: Int?, stale: Bool = false,
                      usableUntil: Date? = nil) -> MovieDiscoveryShelfValue {
        let results = id.map { [MovieSearchLifecycleTestSupport.result(id: $0)] } ?? []
        return MovieDiscoveryShelfValue(shelf: MovieDiscoveryShelf(kind: kind, results: results,
            lastUpdated: date, freshness: stale ? .stale : .fresh),
            freshUntil: date.addingTimeInterval(stale ? -1 : 86_400),
            usableUntil: usableUntil ?? date.addingTimeInterval(7 * 86_400))
    }

    static func input(_ model: MovieSearchViewModel, region: String = "DE",
                      providers: Set<Int> = []) -> MovieSearchDiscoveryInput {
        MovieSearchDiscoveryInput(request: model.discoveryRequest(regionCode: region, preferredProviderIDs: providers))
    }
}

@MainActor
final class MovieDiscoveryEventRecorder {
    var events: [MovieDiscoveryShelfEvent] = []
    var finished = false

    func consume(_ stream: AsyncStream<MovieDiscoveryShelfEvent>) async {
        for await event in stream { events.append(event) }
        finished = true
    }

    func value(_ kind: MovieDiscoveryShelfKind) -> MovieDiscoveryShelfValue? {
        for event in events.reversed() where event.kind == kind {
            switch event {
            case .cached(let value, _), .loaded(let value), .partial(let value, _): return value
            case .failed(_, _, let fallback): return fallback
            case .cancelled: return nil
            case .loading: continue
            }
        }
        return nil
    }
}

private enum MovieDiscoveryTestTimeout: Error { case condition }

@MainActor
func movieDiscoveryEventually(_ message: String, condition: @MainActor () async -> Bool) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: .seconds(10))
    while !(await condition()) {
        try Task.checkCancellation()
        guard clock.now < deadline else {
            Issue.record("\(message)")
            throw MovieDiscoveryTestTimeout.condition
        }
        try await Task.sleep(nanoseconds: 10_000_000)
    }
}
