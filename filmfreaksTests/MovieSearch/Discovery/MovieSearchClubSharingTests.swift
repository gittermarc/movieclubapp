import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubSharingTests {
    @Test func sharedPublicFlightAndFreshDiskHitGetIndependentWindowProjections() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let directory = DataSafetyRuntime.makeIsolatedRoot(component: "club-discovery-sharing")
        defer { try? FileManager.default.removeItem(at: directory) }
        let transport = MovieSearchClubTestTransport()
        let gate = SnapshotBuildTestGate()
        transport.gate = gate
        let service = transport.service(directory: directory)
        // Use the real service endpoints behind an inspectable loader. Release
        // the first page only after both subscriptions are on the same flight.
        let source = MovieDiscoveryShelfSource(
            read: { kind, plan in await service.readCachedResponse(kind: kind, transport: plan) },
            fetch: { kind, plan in await service.fetchStoredResponse(kind: kind, transport: plan) },
            now: transport.clock.now
        )
        let loader = MovieDiscoveryShelfLoader(source: source)
        let client = transport.client(service: service, loader: loader)
        let first = try MovieSearchClubTestWindow(transport, client: client, excluded: 201)
        defer { first.close() }
        let second = try MovieSearchClubTestWindow(transport, client: client, excluded: 202)
        defer { second.close() }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: .personalizedRecommendations,
                                                  request: MovieDiscoveryOriginFixture.request())
        let one = Task { await first.load() }
        let two = Task { await second.load() }
        defer { gate.release(); one.cancel(); two.cancel() }
        try await movieDiscoveryEventually("Both windows must share the same held request.") {
            guard gate.isHolding else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        #expect(transport.subscriptions.count == 2)
        #expect(transport.calls == [11])
        gate.release()
        await one.value
        await two.value
        let raw = try #require(first.row?.value?.unfilteredResponse)
        #expect(raw == second.row?.value?.unfilteredResponse)
        #expect(raw.results.map(\.id) == [201, 202])
        #expect(first.ranked.map(\.result.id) == [202])
        #expect(first.row?.shelf.seedTitle == "Testfilm 12")
        #expect(first.ranked.first?.testedSources.first?.signal?.negativeCount == 1)
        #expect(second.ranked.map(\.result.id) == [201])
        #expect(second.row?.shelf.seedTitle == "Testfilm 11")
        #expect(second.ranked.first?.testedSources.first?.signal?.positiveCount == 1)
        #expect(first.projections == 1)
        #expect(second.projections == 1)

        // A new file store and service see the same cached public films. The
        // third window has its own different pending rating and no exclusions.
        let reader = transport.service(directory: directory)
        let third = try MovieSearchClubTestWindow(transport, client: transport.client(service: reader))
        defer { third.close() }
        try await third.save(1)
        await third.load()
        #expect(third.ranked.map(\.result.id) == [202, 201])
        #expect(third.row?.shelf.seedTitle == nil)
        #expect(third.row?.shelf.freshness == .fresh)
        #expect(third.row?.value?.unfilteredResponse == raw)
        #expect(third.projections == 1)
        #expect(transport.plans == Array(repeating: [11, 12, 13], count: 3))
        #expect(transport.calls == [11, 12, 13])
    }
}
