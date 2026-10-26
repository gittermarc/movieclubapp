import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MoviePlanningEnrichmentServiceTests {
    @Test func finiteTwentyFilmBatchCountsActualEndpointsTogetherAndNeverStartsAnotherPage() async throws {
        let resources = DataSafetyResources(component: "planning-enrichment-budget")
        defer { try? resources.dispose() }
        let repository = TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL))
        let held = MoviePlanningHeldTransport()
        let service = MoviePlanningEnrichmentService(repository: repository,
            transport: .init(facts: { await held.facts($0) }, providers: { await held.providers($0, $1) }))
        let batch = Task {
            await service.runBatch(movieIDs: [0, 1, 1] + Array(2...35),
                needs: .init(providerRegionCode: "de"), consumerID: UUID())
        }
        await held.waitForCalls(3)
        #expect(await held.calls.count == 3)
        #expect(await held.maximumActive == 3)
        await held.releaseAll()
        let result = await batch.value
        #expect(result.movieIDs == Array(1...20))
        #expect(result.results.count == 20)
        #expect(!result.cancelled)
        let calls = await held.calls
        #expect(calls.count == 40)
        #expect(await held.maximumActive <= 3)
        #expect(Set(calls.compactMap { endpoint -> Int? in
            if case .facts(let id) = endpoint { return id }; return nil
        }) == Set(1...20))
        #expect(Set(calls.compactMap { endpoint -> String? in
            if case .providers(_, let region) = endpoint { return region }; return nil
        }) == ["DE"])
        for _ in 0..<20 { await Task.yield() }
        #expect(await held.calls.count == 40)
    }

    @Test func twoWindowsShareTransportAndCancellingOneDoesNotCancelTheOther() async throws {
        let resources = DataSafetyResources(component: "planning-enrichment-consumers")
        defer { try? resources.dispose() }
        let held = MoviePlanningHeldTransport()
        let (subscriptions, subscriptionUpdates) = AsyncStream<(MoviePlanningRequestBroker.Key, Int)>.makeStream()
        let broker = MoviePlanningRequestBroker(onSubscription: { key, count in
            subscriptionUpdates.yield((key, count))
        })
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { await held.facts($0) }, providers: { await held.providers($0, $1) }), broker: broker)
        let consumerA = UUID()
        let consumerB = UUID()
        let a = Task { await service.runBatch(movieIDs: [42, 43, 44, 45], consumerID: consumerA) }
        await held.waitForCalls(3)
        let b = Task { await service.runBatch(movieIDs: [42], consumerID: consumerB) }
        for await (key, count) in subscriptions {
            if key == .facts(42), count == 2 { break }
        }
        #expect(await broker.subscriberCount(for: .facts(42)) == 2)
        await service.cancel(consumerID: consumerA)
        let cancelled = await a.value
        #expect(cancelled.cancelled)
        #expect(await broker.subscriberCount(for: .facts(42)) == 1)
        #expect(await held.calls.count == 3)
        await held.releaseAll()
        let surviving = await b.value
        #expect(surviving.results[42]?.facts?.runtimeMinutes == 110)
        #expect(!surviving.cancelled)
        #expect(await held.calls.filter { $0 == .facts(42) }.count == 1)
        #expect(await held.calls.contains(.facts(45)) == false)
    }

    @Test func lastConsumerCancellationKeepsActualPermitsUntilTransportsHaveExited() async throws {
        let resources = DataSafetyResources(component: "planning-enrichment-cancel-permits")
        defer { try? resources.dispose() }
        let held = MoviePlanningHeldTransport()
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { await held.facts($0) }, providers: { await held.providers($0, $1) }))
        let consumer = UUID()
        let first = Task { await service.runBatch(movieIDs: Array(1...20), consumerID: consumer) }
        await held.waitForCalls(3)
        await service.cancel(consumerID: consumer)
        #expect(await first.value.cancelled)
        let second = Task { await service.runBatch(movieIDs: [101, 102, 103], consumerID: UUID()) }
        for _ in 0..<30 { await Task.yield() }
        #expect(await held.calls.count == 3)
        await held.releaseAll()
        let result = await second.value
        #expect(result.results.count == 3)
        #expect(await held.maximumActive <= 3)
        #expect(await held.calls.count == 6)
    }
}
