import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchRecommendationIsolationTests {
    private typealias Example = MovieSearchPerspectiveExamples
    private typealias Club = MovieTasteClubFixture

    @Test func oneHeldServiceFlightFeedsTwoIndependentPersonalViews() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let root = DataSafetyRuntime.makeIsolatedRoot(component: "acceptance-personal-flight")
        defer { try? FileManager.default.removeItem(at: root) }
        let transport = MovieSearchClubTestTransport()
        let gate = SnapshotBuildTestGate()
        transport.gate = gate
        let service = transport.service(directory: root)
        let loader = MovieDiscoveryShelfLoader(source: MovieDiscoveryShelfSource(
            read: { kind, plan in await service.readCachedResponse(kind: kind, transport: plan) },
            fetch: { kind, plan in await service.fetchStoredResponse(kind: kind, transport: plan) },
            now: transport.clock.now
        ))
        let client = transport.client(service: service, loader: loader)
        let jan = try MovieSearchClubTestWindow(transport, client: client)
        defer { jan.close() }
        let mira = try MovieSearchClubTestWindow(transport, client: client)
        defer { mira.close() }
        Example.prepare(jan.movies, jan.users)
        jan.users.selectedUser = Club.strict
        Example.prepare(mira.movies, mira.users)
        let request = MovieSearchDiscoveryInput.request(watched: jan.movies.movies, backlog: [],
                                                        region: "DE", providers: [])
        let key = MovieDiscoveryCacheKey.cacheKey(kind: Example.kind, request: request)
        let one = Task { await jan.load() }
        let two = Task { await mira.load() }
        defer { gate.release(); one.cancel(); two.cancel() }
        try await movieDiscoveryEventually("Wait for both real subscriptions on the first page.") {
            guard gate.isHolding else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        #expect(transport.calls == [11])
        gate.release()
        await one.value
        await two.value
        let publicValue = try #require(jan.row?.value?.unfilteredResponse)
        try await Example.choose(.personal, in: jan)
        try await Example.choose(.personal, in: mira)
        #expect(jan.row?.value?.unfilteredResponse == publicValue)
        #expect(mira.row?.value?.unfilteredResponse == publicValue)
        #expect(jan.ranked.map(\.result.id) == [201, 202])
        #expect(mira.ranked.map(\.result.id) == [202, 201])
        #expect(jan.ranked.first?.testedMatches.first?.signal.positiveCount == 1)
        #expect(mira.ranked.last?.testedMatches.first?.signal.negativeCount == 1)
        let old = try Example.item(jan.model, id: 201)
        let other = try Example.item(mira.model, id: 202)
        #expect(old.explanation?.summary == "Vorgeschlagen zu „Testfilm 11“")
        #expect(other.explanation?.summary == "Vorgeschlagen zu „Testfilm 12“")
        let context = jan.collection.actionContext
        jan.users.selectedUser = Club.generous
        jan.users.selectedUser = Club.strict
        await jan.load()
        try await Example.choose(.personal, in: jan)
        #expect(!jan.model.acceptsCard(old, action: .detail, context: context))
        #expect(mira.model.acceptsCard(other, action: .detail, context: mira.collection.actionContext))
        #expect(transport.calls == [11, 12])
        #expect(transport.plans.allSatisfy { $0 == [11, 12] })
    }

    @Test func inactiveSearchNeverPreparesOrRanksInResponseToRatings() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        let model = window.model
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: true)
        model.discoverySceneIsActive = false
        try await window.save(1)
        await window.load()
        model.suspend()
        model.discoverySceneIsActive = true
        await window.load()
        #expect(model.discoveryRead == nil)
        #expect(window.projections == 0)
        #expect(transport.subscriptions.isEmpty)
        model.resume()
        await window.load()
        await window.load()
        #expect(window.projections == 1)
        #expect(window.ranked.map(\.result.id) == [202, 201])
        model.suspend()
        try await window.save(9)
        await window.load()
        #expect(window.projections == 1)
        #expect(transport.subscriptions.count == 1)
        model.resume()
        await window.load()
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(window.projections == 2)
        #expect(transport.calls == [11, 12, 13])
    }
}
