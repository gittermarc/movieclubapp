import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubRefreshTests {
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    @Test func retryOfPopularDoesNotLeaveTheNewClubGenerationWaiting() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let transport = MovieSearchClubTestTransport()
        let root = DataSafetyRuntime.makeIsolatedRoot(component: "club-popular-retry")
        defer { try? FileManager.default.removeItem(at: root) }
        let club = transport.client(service: transport.service(directory: root))
        let snapshot = MovieDiscoverySnapshotTestClient.client(now: transport.clock.now) { _, force in
            MovieSearchLifecycleTestSupport.shelves(id: force ? 302 : 301)
        }
        let client = MovieDiscoveryClient(kinds: [kind, .popular]) { request, selected, force in
            let source = selected == [.popular] ? snapshot : club
            return await source.events(request, selected, force)
        }
        let window = try MovieSearchClubTestWindow(transport, client: client)
        defer { window.close() }
        await window.load()
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(window.model.discoveryStates[.popular]?.shelf.results.first?.id == 301)
        try await window.save(1)
        await window.load(force: true, kind: .popular)
        try await dataSafetyEventually("A targeted refresh may encounter newer local evidence.") {
            window.ranked.map(\.result.id) == [202, 201] && !window.model.isLoadingDiscovery
        }
        #expect(window.model.discoveryStates[.popular]?.shelf.results.first?.id == 302)
        #expect(transport.subscriptions == [kind])
        #expect(transport.calls == [11, 12, 13])
        #expect(window.projections == 2)
    }

    @Test func replacementKeepsOnlyStillValidRankedCardsDuringAFullRefresh() async throws {
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("First request.") { window.source.calls.count == 1 }
        try window.reply(0)
        try await dataSafetyEventually("First projection.") { window.completed.contains(0) }
        let previous = try #require(window.clubRow?.value)
        let gate = SnapshotBuildTestGate()
        window.probe.gates[1] = gate
        window.load(force: true)
        try await dataSafetyEventually("Forced refresh.") { window.source.calls.count == 2 }
        #expect(window.source.calls[1].force)
        try window.reply(1, usableFor: 180, firstID: 203)
        try await dataSafetyEventually("The new pool has not been ranked yet.") { gate.isHolding }
        #expect(window.clubRow?.phase == .refreshing)
        #expect(window.clubRow?.value == previous)
        window.probe.now = previous.usableUntil.addingTimeInterval(1)
        #expect(window.cards.isEmpty)
        gate.release()
        try await dataSafetyEventually("Only the newer projection is still valid.") {
            window.completed.contains(1) && window.cards == [203, 202]
        }
        #expect(window.clubRow?.phase == .ready)
        #expect(window.clubRow?.value?.rankedRecommendations?.map(\.result.id) == [203, 202])
    }

    @Test func supersededWaiterCannotCancelAnAdoptedSubscription() async throws {
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Open a single request.") { window.source.calls.count == 1 }
        let first = try #require(window.model.discoveryWaiters[kind])
        window.users.users = [MovieTasteClubFixture.generous]
        window.load()
        try await dataSafetyEventually("The current load owns the shared wait.") {
            window.model.discoveryWaiters[kind] != first
        }
        window.cancelFirstLoad()
        try window.reply(0)
        try await dataSafetyEventually("Both callers must finish on the same response.") {
            window.completed.count == 2
        }
        #expect(window.cards == [202, 201])
        #expect(window.source.calls.count == 1)
        #expect(!window.model.isLoadingDiscovery)
    }

    @Test func missingStoreAuthorityCannotProvideEvenAGenericClubResult() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        window.users.activeRefreshContext = nil
        await window.load()
        #expect(window.row == nil)
        #expect(transport.calls.isEmpty)
        #expect(transport.popularCalls == 1)
        window.users.activate(context: window.movies.ratingWriteContext)
        window.movies.isRepairingMovieCache = true
        await window.load()
        #expect(window.row == nil)
        #expect(transport.calls.isEmpty)
        window.movies.isRepairingMovieCache = false
        await window.load()
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(transport.calls == [11, 12, 13])
        #expect(transport.popularCalls == 1)
    }
}
