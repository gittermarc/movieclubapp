import Foundation
@testable import filmfreaks

/// Local transport with explicit continuations, no timers and no live services.
@MainActor
final class MovieDiscoveryLoaderTestSource {
    struct Call {
        let kind: MovieDiscoveryShelfKind
        let request: MovieDiscoveryRequest
        var continuation: CheckedContinuation<Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>, Never>?
    }

    var calls: [Call] = []
    var cache: [MovieDiscoveryShelfKind: MovieDiscoveryStoredResponse] = [:]
    var reads: [MovieDiscoveryShelfKind] = []
    var active = 0
    var peak = 0
    var date = MovieDiscoveryProgressTestSupport.date
    private var isFinishing = false

    var source: MovieDiscoveryShelfSource {
        MovieDiscoveryShelfSource(read: { kind, request in await self.read(kind, request: request) },
            fetch: { kind, request in await self.fetch(kind, request: request) })
    }

    private func read(_ kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest) -> MovieDiscoveryStoredResponse? {
        reads.append(kind)
        guard let value = cache[kind], date <= value.usableUntil else { return nil }
        return MovieDiscoveryStoredResponse(response: value.response,
            freshness: date <= value.freshUntil ? .fresh : .stale,
            freshUntil: value.freshUntil, usableUntil: value.usableUntil)
    }

    func fetch(_ kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest) async -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure> {
        if isFinishing { return .failure(MovieDiscoveryShelfFailure(message: "Test beendet")) }
        active += 1
        peak = max(peak, active)
        return await withCheckedContinuation { continuation in
            calls.append(Call(kind: kind, request: request, continuation: continuation))
        }
    }

    func resolve(_ index: Int, result: Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>) {
        guard let continuation = calls[index].continuation else { return }
        calls[index].continuation = nil
        active -= 1
        if case .success(let value) = result { cache[calls[index].kind] = value }
        continuation.resume(returning: result)
    }

    func finishAll() {
        isFinishing = true
        for index in calls.indices { resolve(index, result: .failure(MovieDiscoveryShelfFailure(message: "Test beendet"))) }
    }

    func stored(_ kind: MovieDiscoveryShelfKind, ids: [Int] = [1], stale: Bool = false,
                usableUntil: Date? = nil) -> MovieDiscoveryStoredResponse {
        MovieDiscoveryStoredResponse(response: MovieDiscoveryResponse(kind: kind,
            results: ids.map { MovieSearchLifecycleTestSupport.result(id: $0) }, seedTitle: nil, generatedAt: date),
            freshness: stale ? .stale : .fresh,
            freshUntil: date.addingTimeInterval(stale ? -1 : 86_400),
            usableUntil: usableUntil ?? date.addingTimeInterval(7 * 86_400))
    }

    func request(watched: [Movie] = [], backlog: [Movie] = [], limit: Int = 12) -> MovieDiscoveryRequest {
        MovieDiscoveryRequest(existingWatched: watched, existingBacklog: backlog,
            localWatchedKeys: Set(watched.map(MovieSearchMapper.key(for:))),
            localBacklogKeys: Set(backlog.map(MovieSearchMapper.key(for:))), regionCode: "DE", limitPerShelf: limit)
    }
}
