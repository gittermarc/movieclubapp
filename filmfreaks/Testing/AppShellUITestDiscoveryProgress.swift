#if DEBUG
import Foundation
import Combine

/// Optional local responses inside the existing isolated shell. Each pending
/// row is released by a fixture control; there is no network or metadata store.
@MainActor
final class AppShellUITestDiscoveryProgress: ObservableObject {
    struct Pending {
        let kind: MovieDiscoveryShelfKind
        let request: MovieDiscoveryRequest
        let continuation: AsyncStream<MovieDiscoveryShelfEvent>.Continuation
    }

    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-discovery-progress")
    }

    @Published private(set) var counts: [MovieDiscoveryShelfKind: Int] = [:]
    private var pending: [UUID: Pending] = [:]
    private var values: [MovieDiscoveryShelfKind: MovieDiscoveryStoredResponse] = [:]
    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    var client: MovieDiscoveryClient {
        MovieDiscoveryClient(kinds: [.topRated, .popular]) { request, kinds, force in
            await self.events(request: request, kind: kinds[0], force: force)
        }
    }

    private func events(request: MovieDiscoveryRequest, kind: MovieDiscoveryShelfKind,
                        force: Bool) -> AsyncStream<MovieDiscoveryShelfEvent> {
        counts[kind, default: 0] += 1
        let pair = AsyncStream<MovieDiscoveryShelfEvent>.makeStream()
        let id = UUID()
        pair.continuation.yield(.loading(kind))
        if kind == .topRated, values[kind] == nil { values[kind] = stored(kind, stale: true) }
        if let cached = values[kind] {
            let revalidate = force || date > cached.freshUntil
            pair.continuation.yield(.cached(cached.value(for: request), revalidating: revalidate))
            if !revalidate { pair.continuation.finish(); return pair.stream }
        }
        pending[id] = Pending(kind: kind, request: request, continuation: pair.continuation)
        pair.continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pending[id] = nil
            }
        }
        return pair.stream
    }

    func complete(_ kind: MovieDiscoveryShelfKind, fails: Bool = false) {
        for id in Array(pending.keys) {
            guard let row = pending[id], row.kind == kind else { continue }
            pending[id] = nil
            if fails {
                row.continuation.yield(.failed(kind, message: "Lokaler kontrollierter Reihenfehler",
                    fallback: values[kind]?.value(for: row.request)))
            } else {
                let value = stored(kind, stale: false)
                values[kind] = value
                row.continuation.yield(.loaded(value.value(for: row.request)))
            }
            row.continuation.finish()
        }
    }

    private func stored(_ kind: MovieDiscoveryShelfKind, stale: Bool) -> MovieDiscoveryStoredResponse {
        let empty = MovieDiscoveryRequest(existingWatched: [], existingBacklog: [], localWatchedKeys: [],
            localBacklogKeys: [], regionCode: "DE")
        let shelf = AppShellUITestDiscoveryData.shelves(request: empty).shelves.first { $0.kind == kind }
        let generatedAt = stale ? date.addingTimeInterval(-2 * 86_400) : date
        let dates = TMDbMetadataCachePolicy.recommendations.dates(now: generatedAt)
        return MovieDiscoveryStoredResponse(response: MovieDiscoveryResponse(kind: kind,
            results: shelf?.results ?? [], seedTitle: nil, generatedAt: generatedAt),
            freshness: stale ? .stale : .fresh, freshUntil: dates.expiresAt, usableUntil: dates.staleUntil)
    }
}
#endif
