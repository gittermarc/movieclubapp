import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersonPopularityRequestSharingTests {
    @Test func twoConsumersAwaitOneFlightAndCancellingOnePreservesTheOther() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.cancel")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        var firstFinished = false
        var secondEntered = false
        var secondFinished = false
        let first = Task { await store.preloadPopularity(for: [1]); firstFinished = true }
        await source.waitUntilCalls(1)
        let second = Task {
            secondEntered = true
            await store.preloadPopularity(for: [1])
            secondFinished = true
        }
        try await dataSafetyEventually("The second consumer must enter the shared preload.") { secondEntered }
        #expect(!firstFinished)
        #expect(!secondFinished)
        #expect(await source.calls == [1])
        first.cancel()
        await first.value
        #expect(firstFinished)
        #expect(!secondFinished)
        await source.finish(1, value: 6)
        await second.value
        #expect(secondFinished)
        #expect(await source.calls == [1])
        #expect(await source.cancelledFetchIDs.isEmpty)
        #expect(store.popularitySnapshot()[1] == 6)
    }

    @Test func cancellingTheOnlyQueuedConsumerDoesNotStartItsTransport() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.queued.cancel")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let base = Task { await store.preloadPopularity(for: Array(1...6)) }
        await source.waitUntilCalls(6)
        var queuedEntered = false
        let queued = Task {
            queuedEntered = true
            await store.preloadPopularity(for: [7])
        }
        try await dataSafetyEventually("The queued consumer must register behind six running requests.") { queuedEntered }
        queued.cancel()
        await queued.value
        for id in 1...6 { await source.finish(id) }
        await base.value
        #expect(Set(await source.calls) == Set(1...6))
        #expect(store.records[7] == nil)
    }

    @Test func independentParallelCallsShareTheGlobalSixRequestBudget() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.budget")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let first = Task { await store.preloadPopularity(for: Array(1...8)) }
        await source.waitUntilCalls(6)
        var secondEntered = false
        let second = Task {
            secondEntered = true
            await store.preloadPopularity(for: Array(5...12))
        }
        try await dataSafetyEventually("The second batch must join before any transports finish.") { secondEntered }
        #expect(await source.calls.count == 6)
        #expect(await source.active == 6)
        for callIndex in 0..<12 {
            await source.waitUntilCalls(callIndex + 1)
            let calls = await source.calls
            await source.finish(calls[callIndex], value: Double(calls[callIndex]))
        }
        await first.value
        await second.value
        let calls = await source.calls
        #expect(calls.count == 12)
        #expect(Set(calls) == Set(1...12))
        #expect(await source.peak == 6)
        #expect(store.popularitySnapshot().count == 12)
    }

    @Test(arguments: [false, true])
    func aNewerCreditsSeedSurvivesAnOlderHeldFetchAndFetchFailure(fails: Bool) async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.seed")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let task = Task { await store.preloadPopularity(for: [1]) }
        await source.waitUntilCalls(1)
        clock.advance(10)
        let newest = clock.date
        store.seed(personId: 1, popularity: 3, observedAt: newest)
        clock.advance(10)
        if fails { await source.fail(1) } else { await source.finish(1, value: 90) }
        await task.value
        #expect(store.popularitySnapshot()[1] == 3)
        #expect(store.records[1]?.observedAt == newest)
        #expect(store.records[1]?.lastFailureAt == nil)
        #expect(store.isFreshSuccess(for: 1))
    }

    @Test func anUndatedLegacySupplementCannotBlockTheHeldRealObservation() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.shared.undated.seed")
        let clock = PersonPopularityTestClock()
        let source = PersonPopularityHeldTransport()
        let store = PersonPopularityStore(defaults: suite.defaults, now: { clock.date },
                                           fetch: { try await source.fetch($0) })
        let task = Task { await store.preloadPopularity(for: [1]) }
        await source.waitUntilCalls(1)
        store.seed(personId: 1, popularity: 50)
        #expect(store.popularitySnapshot()[1] == 50)
        #expect(!store.isFreshSuccess(for: 1))
        clock.advance(1)
        await source.finish(1, value: 2)
        await task.value
        #expect(store.popularitySnapshot()[1] == 2)
        #expect(store.records[1]?.observedAt == clock.date)
        #expect(store.isFreshSuccess(for: 1))
    }
}
