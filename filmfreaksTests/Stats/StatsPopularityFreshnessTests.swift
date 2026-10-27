import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsPopularityFreshnessTests {
    @Test func aFreshRealZeroIsCompleteWithoutARequest() async throws {
        let fixture = StatsPersonStoreFixture()
        defer { fixture.close() }
        fixture.store.seed(personId: 1, popularity: 0, observedAt: fixture.date)
        let client = StatsPopularityClient.using(fixture.store)
        #expect(client.snapshot()[1] == 0)
        let outcome = try await client.preload([1, 0, -1, 1])
        #expect(outcome == .available)
        #expect(fixture.calls.isEmpty)
    }

    @Test func failedRefreshRetainsLocalValueButReportsIncompleteDuringCooldown() async throws {
        let fixture = StatsPersonStoreFixture()
        defer { fixture.close() }
        fixture.store.seed(personId: 1, popularity: 42,
                           observedAt: fixture.date.addingTimeInterval(-30 * 24 * 60 * 60))
        let client = StatsPopularityClient.using(fixture.store)
        var finished = false
        let waiter = Task { @MainActor in
            let result = try await client.preload([1])
            finished = true
            return result
        }
        try await dataSafetyEventually("The expired value needs an actual person refresh.") { fixture.calls == [1] }
        #expect(client.snapshot()[1] == 42)
        #expect(!finished)
        fixture.finish(1, result: .failure(URLError(.notConnectedToInternet)))
        let outcome = try await waiter.value
        #expect(outcome == .incomplete)
        let retry = try await client.preload([1])
        #expect(retry == .incomplete)
        #expect(client.snapshot()[1] == 42)
        #expect(fixture.calls == [1])
    }

    @Test func sharedCacheSuccessCannotRestoreAnOldStatisticsConsumer() async throws {
        let fixture = StatsPersonStoreFixture()
        defer { fixture.close() }
        let model = StatsViewModel(debounceNanos: 0,
                                  popularityClient: .using(fixture.store))
        let old = StatsIncrementalTestSupport.inputs(context: StatsIncrementalTestSupport.context("A"))
        model.update(old)
        try await dataSafetyEventually("The first consumer must publish locally and hold its person requests.") {
            fixture.calls.count == 3 && model.phase(for: old) == .available
        }
        let oldTask = try #require(model.updateTask)
        let current = StatsIncrementalTestSupport.inputs(context: StatsIncrementalTestSupport.context("B"))
        model.update(current)
        try await dataSafetyEventually("The replacement must publish its own local snapshot.") {
            model.phase(for: current) == .available && model.actorsModel.value(for: current).phase == .loading
        }
        let currentTask = try #require(model.updateTask)
        model.actorsModel.setVisibility(true, for: current)
        #expect(model.snapshot(for: old).filteredMovies.isEmpty)
        #expect(model.actorsModel.value(for: current).actors.map(\.personId) == [1, 2, 3])
        fixture.finish(1, result: .success(1))
        fixture.finish(2, result: .success(100))
        fixture.finish(3, result: .success(0))
        await oldTask.value
        await currentTask.value
        #expect(fixture.calls.count == 3)
        #expect(model.snapshot(for: old).filteredMovies.isEmpty)
        #expect(model.actorsModel.value(for: old).actors.isEmpty)
        #expect(model.actorsModel.value(for: current).phase == .complete)
        #expect(model.actorsModel.value(for: current).hasPendingOrder)
        #expect(model.actorsModel.value(for: current).actors.map(\.personId) == [1, 2, 3])
        model.actorsModel.applyPendingOrder(for: current)
        #expect(model.actorsModel.value(for: current).actors.map(\.personId) == [2, 1, 3])
        #expect(model.snapshot(for: current).overallAverageRating == 7)
    }
}

/// Every resource belongs to this fixture; no live singleton or transport is used.
@MainActor
private final class StatsPersonStoreFixture {
    let suite = "StatsPersonStoreFixture." + UUID().uuidString
    let defaults: UserDefaults
    let date = Date(timeIntervalSince1970: 1_800_000_000)
    private(set) var calls: [Int] = []
    private var waiting: [Int: CheckedContinuation<Double, any Error>] = [:]
    private var closed = false
    lazy var store = PersonPopularityStore(defaults: defaults, now: { [weak self] in
        self?.date ?? .distantPast
    }, fetch: { [weak self] id in
        guard let self else { throw CancellationError() }
        return try await self.fetch(id)
    })

    init() { defaults = UserDefaults(suiteName: suite)! }

    private func fetch(_ id: Int) async throws -> Double {
        guard !closed else { throw CancellationError() }
        calls.append(id)
        return try await withCheckedThrowingContinuation { waiting[id] = $0 }
    }

    func finish(_ id: Int, result: Result<Double, any Error>) {
        waiting.removeValue(forKey: id)?.resume(with: result)
    }

    func close() {
        closed = true
        let continuations = Array(waiting.values)
        waiting.removeAll()
        for continuation in continuations { continuation.resume(throwing: CancellationError()) }
        defaults.removePersistentDomain(forName: suite)
    }
}
