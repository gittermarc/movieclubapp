import Foundation
@testable import filmfreaks

/// The older lifecycle scenarios each model one independent popular shelf.
/// Deliver its cache and refresh as separate events on the real client seam.
/// No production adapter waits for an aggregate load.
@MainActor
final class MovieDiscoverySnapshotTestClient {
    let load: (MovieDiscoveryRequest, Bool) async -> MovieDiscoveryLoadResult
    let now: () -> Date

    init(load: @escaping (MovieDiscoveryRequest, Bool) async -> MovieDiscoveryLoadResult,
         now: @escaping () -> Date) {
        self.load = load
        self.now = now
    }

    static func client(now: @escaping () -> Date = { Date() },
                       load: @escaping (MovieDiscoveryRequest, Bool) async -> MovieDiscoveryLoadResult) -> MovieDiscoveryClient {
        let source = MovieDiscoverySnapshotTestClient(load: load, now: now)
        return MovieDiscoveryClient(kinds: [.popular]) { request, kinds, force in
            await source.events(request: request, kinds: kinds, force: force)
        }
    }

    private func events(request: MovieDiscoveryRequest, kinds: [MovieDiscoveryShelfKind], force: Bool) -> AsyncStream<MovieDiscoveryShelfEvent> {
        let pair = AsyncStream<MovieDiscoveryShelfEvent>.makeStream()
        let operation = Task { @MainActor in
            for kind in kinds {
                pair.continuation.yield(.loading(kind))
                let result = await load(request, force)
                let first = value(result, kind: kind)
                if result.usedStaleCache && !force {
                    pair.continuation.yield(.cached(first, revalidating: true))
                    let refreshed = await load(request, true)
                    pair.continuation.yield(.loaded(value(refreshed, kind: kind)))
                } else {
                    pair.continuation.yield(.loaded(first))
                }
            }
            pair.continuation.finish()
        }
        pair.continuation.onTermination = { _ in operation.cancel() }
        return pair.stream
    }

    private func value(_ result: MovieDiscoveryLoadResult, kind: MovieDiscoveryShelfKind) -> MovieDiscoveryShelfValue {
        let original = result.shelves.first { $0.kind == kind } ?? MovieDiscoveryShelf(kind: kind, results: [])
        let date = now()
        let shelf = MovieDiscoveryShelf(kind: original.kind, title: original.title, subtitle: original.subtitle,
            results: original.results, seedTitle: original.seedTitle, lastUpdated: original.lastUpdated,
            freshness: result.usedStaleCache ? .stale : .fresh, errorMessage: original.errorMessage)
        let policy: TMDbMetadataCachePolicy = shelf.results.isEmpty ? .negativeRecommendations : .recommendations
        let dates = policy.dates(now: original.lastUpdated ?? date)
        return MovieDiscoveryShelfValue(shelf: shelf,
            freshUntil: result.usedStaleCache ? date.addingTimeInterval(-1) : dates.expiresAt,
            usableUntil: result.usedStaleCache ? date.addingTimeInterval(policy.staleDuration) : dates.staleUntil)
    }
}
