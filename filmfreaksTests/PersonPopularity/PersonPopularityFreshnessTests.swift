import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersonPopularityFreshnessTests {
    typealias Support = PersonPopularityTestSupport

    @Test func freshSuccessAvoidsTransportAndExpiresAtExactlyThirtyDays() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.freshness")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityTestTransport(.value(2))
        let store = Support.store(suite, clock: clock, transport: source)
        store.seed(personId: 1, popularity: 15, observedAt: clock.date)
        clock.advance(Support.successTTL - 1)
        #expect(store.isFreshSuccess(for: 1))
        await store.preloadPopularity(for: [1, 1, 0, -1])
        #expect(await source.calls.isEmpty)
        clock.advance(1)
        #expect(!store.isFreshSuccess(for: 1))
        #expect(store.popularitySnapshot()[1] == 15)
        await store.preloadPopularity(for: [1])
        #expect(await source.calls == [1])
        #expect(store.popularitySnapshot()[1] == 2)
        #expect(store.records[1]?.observedAt == clock.date)
        #expect(store.isFreshSuccess(for: 1))
    }

    @Test func failureRetainsLastKnownWithoutRefreshingSuccessAndRetriesAtSixHours() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.failure.known")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityTestTransport(.failure)
        let store = Support.store(suite, clock: clock, transport: source)
        let observation = clock.date.addingTimeInterval(-Support.successTTL)
        store.seed(personId: 2, popularity: 17, observedAt: observation)
        await store.preloadPopularity(for: [2])
        let failedAt = clock.date
        #expect(store.records[2]?.lastFailureAt == failedAt)
        #expect(store.records[2]?.observedAt == observation)
        #expect(store.records[2]?.isFailure == true)
        #expect(store.popularitySnapshot()[2] == 17)
        #expect(!store.isFreshSuccess(for: 2))
        clock.advance(Support.failureTTL - 1)
        await store.preloadPopularity(for: [2])
        #expect(await source.calls == [2])
        clock.advance(1)
        await source.setResponse(.value(4))
        await store.preloadPopularity(for: [2])
        #expect(await source.calls == [2, 2])
        #expect(store.records[2]?.lastFailureAt == nil)
        #expect(store.records[2]?.observedAt == clock.date)
        #expect(store.popularitySnapshot()[2] == 4)
        #expect(store.isFreshSuccess(for: 2))
    }

    @Test func missingFailureIsAbsentFromSnapshotButSuccessfulZeroIsPresentAndFresh() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.failure.missing")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityTestTransport(.failure)
        let store = Support.store(suite, clock: clock, transport: source)
        await store.preloadPopularity(for: [3])
        #expect(store.records[3]?.lastKnownPopularity == nil)
        #expect(store.records[3]?.observedAt == nil)
        #expect(store.popularitySnapshot()[3] == nil)
        await source.setResponse(.value(0))
        clock.advance(Support.failureTTL)
        await store.preloadPopularity(for: [3])
        #expect(store.records[3]?.lastKnownPopularity == 0)
        #expect(store.popularitySnapshot()[3] == 0)
        #expect(store.isFreshSuccess(for: 3))
        #expect(await source.calls == [3, 3])
    }

    @Test(arguments: [Double.nan, Double.infinity, -Double.infinity, -1])
    func invalidTransportValueCreatesFailureWithoutAUsableValue(value: Double) async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.invalid.transport")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityTestTransport(.value(value))
        let store = Support.store(suite, clock: clock, transport: source)
        await store.preloadPopularity(for: [4])
        #expect(store.records[4]?.isFailure == true)
        #expect(store.records[4]?.observedAt == nil)
        #expect(store.popularitySnapshot()[4] == nil)
    }
}
