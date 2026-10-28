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
        let store = PersonPopularityStore.shared
        await store.preloadPopularity(for: ids)
        let incomplete = ids.filter { $0 > 0 }.contains { id in
            store.records[id] == nil || store.records[id]?.isFailure == true
        }
        return incomplete ? .incomplete : .available
    })
}
