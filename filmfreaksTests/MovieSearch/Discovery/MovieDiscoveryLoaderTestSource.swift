import Foundation
import Synchronization
@testable import filmfreaks

/// The service reads synchronously on its actor while a test advances time on MainActor.
private nonisolated final class MovieDiscoveryProgressClock: Sendable {
    private let storage: Mutex<Date>

    init(_ date: Date) { storage = Mutex(date) }

    var date: Date {
        get { storage.withLock { $0 } }
        set { storage.withLock { $0 = newValue } }
    }
}

/// Local transport with explicit continuations, no timers and no live services.
@MainActor
final class MovieDiscoveryLoaderTestSource {
    struct Call {
        let kind: MovieDiscoveryShelfKind
        let transport: MovieDiscoveryTransport
        var continuation: CheckedContinuation<Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>, Never>?
    }

    var calls: [Call] = []
    var cache: [MovieDiscoveryShelfKind: MovieDiscoveryStoredResponse] = [:]
    var reads: [MovieDiscoveryShelfKind] = []
    var active = 0
    var peak = 0
    private let clock = MovieDiscoveryProgressClock(MovieDiscoveryProgressTestSupport.date)
    var now: @Sendable () -> Date { { [clock] in clock.date } }
    var date: Date {
        get { clock.date }
        set { clock.date = newValue }
    }
    private var isFinishing = false

    var source: MovieDiscoveryShelfSource {
        MovieDiscoveryShelfSource(read: { kind, _ in await self.read(kind) },
            fetch: { kind, transport in await self.fetch(kind, transport: transport) },
            now: now)
    }

    private func read(_ kind: MovieDiscoveryShelfKind) -> MovieDiscoveryStoredResponse? {
        reads.append(kind)
        guard let value = cache[kind], date <= value.usableUntil else { return nil }
        return MovieDiscoveryStoredResponse(response: value.response,
            freshness: date <= value.freshUntil ? .fresh : .stale,
            freshUntil: value.freshUntil, usableUntil: value.usableUntil)
    }

    func fetch(_ kind: MovieDiscoveryShelfKind, transport: MovieDiscoveryTransport) async
        -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure> {
        if isFinishing { return .failure(MovieDiscoveryShelfFailure(message: "Test beendet")) }
        active += 1
        peak = max(peak, active)
        return await withCheckedContinuation { continuation in
            calls.append(Call(kind: kind, transport: transport, continuation: continuation))
        }
    }

    func resolve(_ index: Int, result: Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>) {
        guard let continuation = calls[index].continuation else { return }
        calls[index].continuation = nil
        active -= 1
        if case .success(let value) = result, !value.isPartial { cache[calls[index].kind] = value }
        continuation.resume(returning: result)
    }

    func finishAll() {
        isFinishing = true
        for index in calls.indices { resolve(index, result: .failure(MovieDiscoveryShelfFailure(message: "Test beendet"))) }
    }

    func stored(_ kind: MovieDiscoveryShelfKind, ids: [Int] = [1], stale: Bool = false,
                usableUntil: Date? = nil) -> MovieDiscoveryStoredResponse {
        MovieDiscoveryStoredResponse(response: MovieDiscoveryResponse(kind: kind,
            results: ids.map { MovieSearchLifecycleTestSupport.result(id: $0) }, generatedAt: date),
            freshness: stale ? .stale : .fresh,
            freshUntil: date.addingTimeInterval(stale ? -1 : 86_400),
            usableUntil: usableUntil ?? date.addingTimeInterval(7 * 86_400))
    }

    func recommendations(seed: Int, ids: [Int], additionalSeed: Int? = nil,
                         partial: Bool = false) -> MovieDiscoveryStoredResponse {
        let origins = ids.enumerated().map { index, id in
            MovieDiscoveryOrigin(movieID: id, seedID: seed, source: .recommendations, position: index + 1)
        }
        let response = MovieDiscoveryResponse(kind: .personalizedRecommendations,
            results: ids.map { MovieSearchLifecycleTestSupport.result(id: $0) },
            generatedAt: date, seedIDs: additionalSeed.map { [seed, $0] } ?? [seed], origins: origins)
        let dates = TMDbMetadataCachePolicy.recommendations.dates(now: date)
        return MovieDiscoveryStoredResponse(response: response, freshness: partial ? nil : .fresh,
            freshUntil: partial ? date : dates.expiresAt,
            usableUntil: partial ? date.addingTimeInterval(15 * 60) : dates.staleUntil, isPartial: partial)
    }

    func request(watched: [Movie] = [], backlog: [Movie] = [], limit: Int = 12) -> MovieDiscoveryRequest {
        MovieDiscoveryRequest(existingWatched: watched, existingBacklog: backlog,
            localWatchedKeys: Set(watched.map(MovieSearchMapper.key(for:))),
            localBacklogKeys: Set(backlog.map(MovieSearchMapper.key(for:))), regionCode: "DE", limitPerShelf: limit)
    }
}
