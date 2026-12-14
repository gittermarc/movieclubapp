#if DEBUG
import Dispatch
import Foundation

/// Hold MovieStore's real startup enrichment pool at its credits transport.
/// One shared gate keeps all three workers waiting without one task per movie.
@MainActor
final class PerformanceCastTail {
    nonisolated enum Failure: Error { case invalidRun, unexpectedTarget, invalidResult }
    private let source: PerformanceCacheSource
    private let fails: Bool
    private let gate = AsyncStream<Void>.makeStream()
    private var waiter: Task<Void, Never>?
    private var firstCall: UInt64?
    private var released = false
    private var requests: [Int] = []
    private var delivered: [Int: TMDbCredits] = [:]
    private var unexpectedDetails = false
    var pendingCount: Int { released ? 0 : requests.count }

    init(caches: PerformanceCaches, fails: Bool) {
        source = caches.source
        self.fails = fails
    }

    deinit { gate.continuation.finish() }

    func makeService() -> OptionalMovieMetadataService {
        let clock = AppShellUITestClubData.now
        return OptionalMovieMetadataService(transport: .init(
            credits: { [weak self] id in
                if let wait = self?.register(id) { await wait.value }
                guard let self, self.released else { throw CancellationError() }
                if self.fails { throw URLError(.notConnectedToInternet) }
                let result = try await self.source.credits(id)
                self.delivered[id] = result
                return result
            },
            details: { [weak self] _ in
                self?.unexpectedDetails = true
                throw Failure.unexpectedTarget
            }
        ), now: { clock }, allowsRequests: { DataSafetyRuntime.requiresIsolation })
    }

    private func register(_ id: Int) -> Task<Void, Never>? {
        requests.append(id)
        guard !released else { return nil }
        if waiter == nil {
            firstCall = DispatchTime.now().uptimeNanoseconds
            let stream = gate.stream
            waiter = Task { for await _ in stream {} }
        }
        return waiter
    }

    func finish(store: MovieStore) async throws -> [String: Double] {
        guard !released else { throw Failure.invalidRun }
        let context = store.optionalMetadataContext()
        let watched = store.movies
        var backlog = store.backlogMovies
        let targets = backlog.indices.filter { backlog[$0].cast?.contains(where: { $0.personId < 0 }) == true }
        let ids = Set(targets.compactMap { backlog[$0].tmdbId })
        let held = pendingCount
        let release = DispatchTime.now().uptimeNanoseconds
        released = true
        gate.continuation.finish()
        await store.castMetadataEnrichment.waitForCurrentRun()
        let end = DispatchTime.now().uptimeNanoseconds
        try Task.checkCancellation()
        guard let firstCall, held > 0, held <= 3, store.optionalMetadataIsCurrent(context),
              !unexpectedDetails, !ids.isEmpty, ids.count == backlog.count / 5,
              ids.count == targets.count, requests.count == targets.count,
              Set(requests) == ids else { throw Failure.invalidRun }
        for index in targets {
            guard let id = backlog[index].tmdbId, let credits = delivered[id] else { continue }
            guard credits.cast.count == 8 else { throw Failure.invalidResult }
            backlog[index].cast = credits.cast.map { CastMember(personId: $0.id, name: $0.name) }
        }
        guard delivered.count == (fails ? 0 : targets.count),
              watched == store.movies, backlog == store.backlogMovies else { throw Failure.invalidResult }
        return [
            "castWaitMS": Double(release - firstCall) / 1_000_000,
            "castActiveMS": Double(end - release) / 1_000_000,
            "castCalls": Double(requests.count),
            "castUpdated": Double(delivered.count)
        ]
    }
}
#endif
