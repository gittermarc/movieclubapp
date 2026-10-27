import Combine
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersonPopularitySeedPersistenceTests {
    @Test func bulkPublishesAndPersistsOnceAndReloadKeepsTheOriginalObservation() throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.bulk")
        let clock = PersonPopularityTestClock()
        let metrics = PersonPopularityTestMetrics()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
            fetch: { _ in throw PersonPopularityTestError.offline }, didPersist: { metrics.persists += 1 })
        let subscription = store.$records.dropFirst().sink { _ in metrics.publications += 1 }
        defer { subscription.cancel() }
        let observed = clock.date.addingTimeInterval(-100)
        store.ingestPopularity(seeds: [.init(personId: 1, popularity: 8),
            .init(personId: 2, popularity: 0), .init(personId: 1, popularity: 8),
            .init(personId: -3, popularity: 8), .init(personId: 4, popularity: .nan)], observedAt: observed)
        #expect(metrics.publications == 1)
        #expect(metrics.persists == 1)
        #expect(store.popularitySnapshot() == [1: 8, 2: 0])
        clock.advance(500)
        store.ingestPopularity(seeds: [.init(personId: 1, popularity: 8)], observedAt: observed)
        #expect(metrics.publications == 1)
        #expect(metrics.persists == 1)
        let reloaded = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                             fetch: { _ in throw PersonPopularityTestError.offline })
        #expect(reloaded.records[1]?.observedAt == observed)
        #expect(reloaded.records[2]?.observedAt == observed)
        #expect(reloaded.popularitySnapshot() == [1: 8, 2: 0])
    }

    @Test func latestDatedObservationWinsEvenWhenPopularityFallsAndUndatedOnlyFillsMissing() throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.seeds")
        let clock = PersonPopularityTestClock()
        let store = PersonPopularityTestSupport.store(suite, clock: clock, transport: .init())
        let old = clock.date.addingTimeInterval(-100)
        store.seed(personId: 1, popularity: 80, observedAt: old)
        store.seed(personId: 1, popularity: 3, observedAt: clock.date)
        store.seed(personId: 1, popularity: 100, observedAt: old)
        store.seed(personId: 1, popularity: 200)
        #expect(store.popularitySnapshot()[1] == 3)
        #expect(store.records[1]?.observedAt == clock.date)
        store.seed(personId: 2, popularity: 11)
        store.seed(personId: 2, popularity: 200)
        #expect(store.popularitySnapshot()[2] == 11)
        #expect(store.records[2]?.observedAt == nil)
        #expect(!store.isFreshSuccess(for: 2))
        store.seed(personId: 2, popularity: 0, observedAt: old)
        #expect(store.popularitySnapshot()[2] == 0)
        #expect(store.records[2]?.observedAt == old)
    }

    @Test func invalidSeedIDsAndValuesNeverPublishOrPersist() throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.invalid.seed")
        let clock = PersonPopularityTestClock()
        let metrics = PersonPopularityTestMetrics()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
            fetch: { _ in 1 }, didPersist: { metrics.persists += 1 })
        let subscription = store.$records.dropFirst().sink { _ in metrics.publications += 1 }
        defer { subscription.cancel() }
        store.ingestPopularity(seeds: [.init(personId: 0, popularity: 1),
            .init(personId: -1, popularity: 1), .init(personId: 1, popularity: -1),
            .init(personId: 2, popularity: .infinity), .init(personId: 3, popularity: -.infinity),
            .init(personId: 4, popularity: .nan)], observedAt: clock.date)
        #expect(store.records.isEmpty)
        #expect(metrics.publications == 0)
        #expect(metrics.persists == 0)
        #expect(suite.defaults.data(forKey: PersonPopularityTestSupport.key) == nil)
    }
}
