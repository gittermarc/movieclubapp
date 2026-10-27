import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersonPopularityRequestProvenanceTests {
    @Test(arguments: [false, true])
    func anOldDatedCacheSupplementDoesNotOutrankANewerRequest(fails: Bool) async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.old.cache")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let task = Task { await store.preloadPopularity(for: [1]) }
        await source.waitUntilCalls(1)
        let cacheDate = clock.date.addingTimeInterval(-PersonPopularityTestSupport.successTTL)
        store.seed(personId: 1, popularity: 50, observedAt: cacheDate)
        clock.advance(1)
        if fails { await source.fail(1) } else { await source.finish(1, value: 2) }
        await task.value
        if fails {
            #expect(store.popularitySnapshot()[1] == 50)
            #expect(store.records[1]?.observedAt == cacheDate)
            #expect(store.records[1]?.lastFailureAt == clock.date)
            #expect(!store.isFreshSuccess(for: 1))
        } else {
            #expect(store.popularitySnapshot()[1] == 2)
            #expect(store.records[1]?.observedAt == clock.date)
            #expect(store.records[1]?.lastFailureAt == nil)
            #expect(store.isFreshSuccess(for: 1))
        }
    }

    @Test(arguments: [false, true])
    func anAcceptedSeedOwnsItsVersionEvenWhenTheInjectedClockHasNotAdvanced(fails: Bool) async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.fixed.clock")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let task = Task { await store.preloadPopularity(for: [1]) }
        await source.waitUntilCalls(1)
        store.seed(personId: 1, popularity: 3, observedAt: clock.date)
        if fails { await source.fail(1) } else { await source.finish(1, value: 90) }
        await task.value
        #expect(store.popularitySnapshot()[1] == 3)
        #expect(store.records[1]?.observedAt == clock.date)
        #expect(store.records[1]?.lastFailureAt == nil)
    }
}
