import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubLifetimeTests {
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    @Test func aNewDateChangesOnlyTheClubPlanAndLeavesOtherRowsInPlace() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        await window.load()
        let popular = try #require(window.model.discoveryStates[.popular])
        #expect(popular.shelf.results.map(\.id) == [301])
        window.model.discoveryScrollPositionID = "popular"
        window.model.shelfScrollPositionIDs["popular"] = 301
        let gate = SnapshotBuildTestGate()
        transport.gate = gate
        try #require(window.movies.movies.map(\.tmdbId) == [11, 12, 13])
        window.movies.movies[2].watchedDate = MovieTasteClubFixture.date.addingTimeInterval(10)
        let replacement = Task { await window.load() }
        defer { gate.release(); replacement.cancel() }
        try await dataSafetyEventually("The changed plan must fetch its own first page.") { gate.isHolding }
        #expect(window.row?.value == nil)
        #expect(window.model.discoveryStates[.popular] == popular)
        gate.release()
        await replacement.value
        #expect(window.row?.value?.unfilteredResponse?.seedIDs == [13, 11, 12])
        #expect(transport.plans == [[11, 12, 13], [13, 11, 12]])
        #expect(transport.calls == [11, 12, 13, 13, 11, 12])
        #expect(transport.popularCalls == 1)
        #expect(transport.subscriptions.count == 3)
        #expect(window.model.discoveryScrollPositionID == "popular")
        #expect(window.model.shelfScrollPositionIDs["popular"] == 301)
    }

    @Test func localProjectionRetainsDeadlineAndFallbackUsesLatestClubEvidence() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        await window.load()
        let original = try #require(window.row?.value)
        transport.clock.date = original.freshUntil
        try await window.save(1)
        await window.load()
        #expect(window.row?.shelf.results.map(\.id) == [202, 201])
        #expect(window.row?.value?.freshUntil == original.freshUntil)
        #expect(transport.subscriptions.count == 1)

        transport.clock.date = original.freshUntil.addingTimeInterval(1)
        transport.failingSeeds = [13]
        let gate = SnapshotBuildTestGate()
        transport.gate = gate
        let refresh = Task { await window.load() }
        defer { gate.release(); refresh.cancel() }
        try await dataSafetyEventually("The stale ranked row must remain visible during regular revalidation.") {
            gate.isHolding && window.row?.phase == .refreshing && window.row?.shelf.freshness == .stale
        }
        #expect(window.row?.shelf.results.map(\.id) == [202, 201])
        gate.release()
        await refresh.value
        #expect(window.row?.phase == .failed)
        #expect(window.row?.canRetry == true)
        #expect(window.row?.shelf.isPartial == false)
        #expect(window.row?.shelf.results.map(\.id) == [202, 201])
        #expect(window.ranked.first?.testedSources.first?.origin.seedID == 12)
        #expect(window.row?.value?.usableUntil == original.usableUntil)

        try await window.save(9)
        await window.load()
        #expect(window.row?.phase == .failed)
        #expect(window.row?.errorMessage != nil)
        #expect(window.row?.shelf.results.map(\.id) == [201, 202])
        transport.clock.date = original.usableUntil.addingTimeInterval(1)
        #expect(window.row?.value == nil)
        #expect(window.ranked.isEmpty)
        #expect(transport.subscriptions == [kind, kind])
        #expect(transport.calls == [11, 12, 13, 11, 12, 13])
    }

    @Test func partialResultsCanBeReorderedButOnlyRetryStartsTheNextFetch() async throws {
        let transport = MovieSearchClubTestTransport()
        transport.failingSeeds = [13]
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        await window.load()
        let initial = try #require(window.row)
        let expires = try #require(initial.value?.usableUntil)
        #expect(initial.phase == .partial)
        #expect(initial.shelf.results.map(\.id) == [201, 202])
        #expect(expires == transport.clock.date.addingTimeInterval(900))
        transport.clock.date = expires
        try await window.save(1)
        await window.load()
        #expect(window.row?.phase == .partial)
        #expect(window.row?.errorMessage == initial.errorMessage)
        #expect(window.row?.shelf.freshness == nil)
        #expect(window.row?.value?.usableUntil == expires)
        #expect(window.ranked.map(\.result.id) == [202, 201])
        transport.clock.date = expires.addingTimeInterval(1)
        await window.load()
        #expect(window.row?.phase == .failed)
        #expect(window.row?.value == nil)
        #expect(transport.subscriptions == [kind])
        transport.failingSeeds = []
        await window.load(force: true, kind: kind)
        #expect(window.row?.phase == .ready)
        #expect(window.row?.errorMessage == nil)
        #expect(window.ranked.map(\.result.id) == [202, 201])
        #expect(transport.subscriptions == [kind, kind])
        #expect(transport.calls == [11, 12, 13, 11, 12, 13])
    }
}
