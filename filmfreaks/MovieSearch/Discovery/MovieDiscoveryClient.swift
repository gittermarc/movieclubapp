import Foundation

/// A finite stream per consumer. Only local injections restrict kinds; live
/// discovery always uses the existing canonical allCases order.
nonisolated struct MovieDiscoveryClient: Sendable {
    let kinds: [MovieDiscoveryShelfKind]
    let events: @Sendable (MovieDiscoveryRequest, [MovieDiscoveryShelfKind], Bool) async -> AsyncStream<MovieDiscoveryShelfEvent>

    init(kinds: [MovieDiscoveryShelfKind] = MovieDiscoveryShelfKind.allCases,
         events: @escaping @Sendable (MovieDiscoveryRequest, [MovieDiscoveryShelfKind], Bool) async -> AsyncStream<MovieDiscoveryShelfEvent>) {
        self.kinds = MovieDiscoveryShelfKind.allCases.filter { kinds.contains($0) }
        self.events = events
    }

    // One live service bounds/deduplicates discovery across window consumers.
    // Tests inject their own clients, transports and cache directories.
    static let live: MovieDiscoveryClient = {
        let service = MovieDiscoveryService()
        return MovieDiscoveryClient { request, kinds, force in
            await service.events(request: request, kinds: kinds, forceRefresh: force)
        }
    }()
}
