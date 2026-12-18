import Foundation
import Testing
@testable import filmfreaks

extension MovieSearchViewModelProgressRaceTests {
    private typealias Example = MovieSearchPerspectiveExamples
    private typealias Club = MovieTasteClubFixture

    @Test func switchingPerspectivesDuringTheSamePublicFlightOnlyRanksTheCurrentAudience() async throws {
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        Example.prepare(window.movies, window.users)
        let gate = SnapshotBuildTestGate()
        window.source.gates[0] = gate
        window.load()
        try await dataSafetyEventually("Hold the shared plan before the first publication.") { gate.isHolding }
        let model = window.model
        try Example.select(.personal, model: model, collection: window.collection)
        window.load()
        try await dataSafetyEventually("The personal read must reuse the in-flight public plan.") {
            model.discoveryRead?.key.perspective == .personal
        }
        try #require(window.source.calls.count == 1)
        try sendSharedResponse(to: window)
        gate.release()
        try await dataSafetyEventually("Both waiters must finish on the personal result.") {
            window.completed.count == 2 && window.cards == [202, 201]
        }
        #expect(window.probe.memberships == [[Club.generous.id]])
        #expect(window.source.calls.count == 1)
        let first = try Example.item(model, id: 202)
        #expect(first.explanation?.summary == "Vorgeschlagen zu „Testfilm 12“")
    }

    private func sendSharedResponse(to window: MovieSearchClubRaceFixture) throws {
        let request = window.source.calls[0].request
        try #require(request.seedPlan.ids == [11, 12])
        let response = try MovieRecommendationFixture.response([
            [MovieDiscoveryOriginFixture.hit(201, genres: [28])],
            [MovieDiscoveryOriginFixture.hit(202, genres: [18])]
        ], seeds: [11, 12])
        let deadline = window.probe.now.addingTimeInterval(120)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: deadline, usableUntil: deadline)
        window.source.send(.loaded(stored.value(for: request)), call: 0, finish: true)
    }

    @Test func removingTheSelectedMemberRetiresAnUnfinishedRankingEvenAfterImmediateReinsertion() async throws {
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        Example.prepare(window.movies, window.users)
        let model = window.model
        let context = window.collection.actionContext
        window.load()
        try await dataSafetyEventually("Wait for the only public request.") { window.source.calls.count == 1 }
        try sendSharedResponse(to: window)
        try await dataSafetyEventually("The club must appear first.") { window.completed.contains(0) }
        let gate = SnapshotBuildTestGate()
        window.probe.gates[1] = gate
        try Example.select(.personal, model: model, collection: window.collection)
        window.load()
        try await dataSafetyEventually("Hold Mira's local ranking.") { gate.isHolding }
        let oldRank = try #require(model.club.task)
        #expect(window.probe.memberships[1] == [Club.generous.id])
        window.users.users = [Club.strict]
        window.users.users = [Club.strict, Club.generous]
        #expect(model.perspective == .club)
        #expect(!window.collection.isCurrent(context))
        #expect(window.cards.isEmpty)
        window.load()
        try await dataSafetyEventually("The club must not wait for the cancelled personal projection.") {
            window.completed.contains(2) && window.cards == [201, 202]
        }
        let current = try #require(model.clubCards)
        gate.release()
        await oldRank.value
        #expect(window.probe.returned[1] == [202, 201])
        #expect(model.clubCards == current)
        #expect(window.cards == [201, 202])
        #expect(window.source.calls.count == 1)
    }

    @Test func aProfileRoundTripCannotCancelTheIndependentTitlePagination() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        let first = MovieSearchLifecycleTestSupport.response(id: 701)
        let next = MovieSearchLifecycleTestSupport.response(id: 702, page: 2)
        let gate = SnapshotBuildTestGate()
        var dependencies = window.model.dependencies
        dependencies.searchMoviesPaged = { _, page in
            if page == 1 { return first }
            await gate.wait()
            return next
        }
        let model = MovieSearchViewModel(existingWatched: [], dependencies: dependencies)
        defer { gate.release(); model.suspend() }
        model.bindDiscovery(to: window.collection, defaults: window.store.defaults)
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        let context = window.collection.actionContext
        try Example.select(.personal, model: model, collection: window.collection)
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false, kind: Example.kind)
        let old = try #require(model.clubCards)
        model.discoveryScrollPositionID = "popular"
        model.shelfScrollPositionIDs["popular"] = 301
        model.shelfScrollPositionIDs[Example.kind.rawValue] = 202
        model.startSearch(query: "  Nachtzug ", reset: true)
        try await dataSafetyEventually("Wait for the first page.") { model.results.map(\.id) == [701] }
        model.scrollPositionID = 701
        model.startLoadMore(query: model.query)
        try await dataSafetyEventually("Hold the next title page.") { gate.isHolding }
        let pending = try #require(model.paginationTask)
        window.users.selectedUser = Club.strict
        window.users.selectedUser = Club.generous
        #expect(model.perspective == .club)
        #expect(model.shelfScrollPositionIDs[Example.kind.rawValue] == nil)
        let accepted = model.selectPerspective(.club, from: old, context: context)
        #expect(!accepted)
        #expect(model.isLoadingMore)
        gate.release()
        await pending.value
        #expect(model.query == "  Nachtzug ")
        #expect(model.submittedSearchQuery == "Nachtzug")
        #expect(model.results.map(\.id) == [701, 702])
        #expect(model.currentPage == 2)
        #expect(model.scrollPositionID == 701)
        #expect(model.discoveryScrollPositionID == "popular")
        #expect(model.shelfScrollPositionIDs["popular"] == 301)
        #expect(transport.popularCalls == 1)
    }
}
