import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MoviePlanningEnrichmentRegionTests {
    @Test func regionRoundTripDoesNotReviveCanceledBatchesOrStartTheirQueuedEndpoints() async throws {
        let resources = DataSafetyResources(component: "planning-enrichment-region-roundtrip")
        defer { try? resources.dispose() }
        let held = MoviePlanningHeldTransport()
        let (subscriptions, subscriptionUpdates) = AsyncStream<(MoviePlanningRequestBroker.Key, Int)>.makeStream()
        let broker = MoviePlanningRequestBroker(onSubscription: { key, count in
            subscriptionUpdates.yield((key, count))
        })
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { await held.facts($0) }, providers: { await held.providers($0, $1) }),
            broker: broker)
        let consumerA = UUID()
        let consumerB = UUID()
        let consumerC = UUID()
        let a = Task { await service.runBatch(movieIDs: [42, 43, 44, 45],
            needs: .init(facts: false, providerRegionCode: "DE"), consumerID: consumerA) }
        await held.waitForCalls(3)
        await service.cancel(consumerID: consumerA)
        #expect(await a.value.cancelled)
        let b = Task { await service.runBatch(movieIDs: [42],
            needs: .init(facts: false, providerRegionCode: "US"), consumerID: consumerB) }
        for await (key, _) in subscriptions {
            if key == .providers(42, "US") { break }
        }
        await service.cancel(consumerID: consumerB)
        #expect(await b.value.cancelled)
        let c = Task { await service.runBatch(movieIDs: [42],
            needs: .init(facts: false, providerRegionCode: "DE"), consumerID: consumerC) }
        for await (key, _) in subscriptions {
            if key == .providers(42, "DE") { break }
        }
        #expect(await held.calls.count == 3)
        await held.releaseAll()
        let result = await c.value
        #expect(!result.cancelled)
        #expect(result.results[42]?.providers?.outcome == .noOffers)
        #expect(result.results[42]?.providers?.isConfirmedFresh == true)
        let endpoints = await held.calls
        #expect(endpoints.contains(.providers(42, "US")) == false)
        #expect(endpoints.contains(.providers(45, "DE")) == false)
        #expect(endpoints.filter { $0 == .providers(42, "DE") }.count == 2)
        #expect(await held.maximumActive <= 3)
    }
}
