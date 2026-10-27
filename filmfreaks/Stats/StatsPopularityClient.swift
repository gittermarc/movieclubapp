import Foundation

/// An adapter to the existing shared store, not another person service.
/// Tests provide both closures and never open the live singleton.
nonisolated struct StatsPopularityClient: Sendable {
    nonisolated enum Outcome: Equatable, Sendable { case available, incomplete }

    let snapshot: @MainActor @Sendable () -> [Int: Double]
    let preload: @MainActor @Sendable ([Int]) async throws -> Outcome

    static let live = StatsPopularityClient(snapshot: {
        PersonPopularityStore.shared.popularitySnapshot()
    }, preload: { ids in
        try await using(PersonPopularityStore.shared).preload(ids)
    })

    /// The same adapter is constructible with a local store. Last-known sorting
    /// values do not imply that this consumer's enrichment is complete.
    @MainActor
    static func using(_ store: PersonPopularityStore) -> StatsPopularityClient {
        StatsPopularityClient(snapshot: {
            store.popularitySnapshot()
        }, preload: { ids in
            try Task.checkCancellation()
            await store.preloadPopularity(for: ids)
            try Task.checkCancellation()
            return ids.filter { $0 > 0 }.allSatisfy { store.isFreshSuccess(for: $0) }
                ? .available : .incomplete
        })
    }
}
