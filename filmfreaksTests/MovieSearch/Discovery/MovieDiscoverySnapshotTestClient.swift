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

    static func client(now: @escaping () -> Date,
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
                let event = delivery(result, kind: kind)
                if case .loaded(let first) = event, result.usedStaleCache, !force {
                    pair.continuation.yield(.cached(first, revalidating: true))
                    let refreshed = await load(request, true)
                    pair.continuation.yield(delivery(refreshed, kind: kind))
                } else {
                    pair.continuation.yield(event)
                }
            }
            pair.continuation.finish()
        }
        pair.continuation.onTermination = { _ in operation.cancel() }
        return pair.stream
    }

    private func delivery(_ result: MovieDiscoveryLoadResult, kind: MovieDiscoveryShelfKind) -> MovieDiscoveryShelfEvent {
        guard !Task.isCancelled, !result.cancelledKinds.contains(kind) else { return .cancelled(kind) }
        let original = result.shelves.first { $0.kind == kind } ?? MovieDiscoveryShelf(kind: kind, results: [])
        let date = now()
        let isStale = original.freshness.map { $0 == .stale } ?? result.usedStaleCache
        let shelf = MovieDiscoveryShelf(kind: original.kind, title: original.title, subtitle: original.subtitle,
            results: original.results, seedTitle: original.seedTitle, lastUpdated: original.lastUpdated,
            freshness: original.isPartial ? nil : (isStale ? .stale : .fresh), errorMessage: original.errorMessage,
            isPartial: original.isPartial, origins: original.origins)
        let policy: TMDbMetadataCachePolicy = shelf.results.isEmpty ? .negativeRecommendations : .recommendations
        let created = original.lastUpdated ?? date
        if original.isPartial {
            let value = MovieDiscoveryShelfValue(shelf: shelf,
                freshUntil: created, usableUntil: created.addingTimeInterval(15 * 60))
            return .partial(value, message: original.errorMessage ?? "Unvollständige Testantwort")
        }
        let dates = policy.dates(now: created)
        let value = MovieDiscoveryShelfValue(shelf: shelf,
            freshUntil: isStale ? date.addingTimeInterval(-1) : dates.expiresAt,
            usableUntil: dates.staleUntil)
        if let message = original.errorMessage {
            return .failed(kind, message: message, fallback: original.freshness == nil ? nil : value.at(date))
        }
        return .loaded(value)
    }
}
