import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubPoolTests {
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations
    private typealias Source = MovieDiscoveryOriginFixture

    @Test func thirteenthRawHitCanLeadTheTwelveCardsAfterAMemberChange() async throws {
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Open the club request.") { window.source.calls.count == 1 }
        let first = (0..<12).map { Source.hit(301 + $0, genres: [28]) }
        let response = try MovieRecommendationFixture.response([first, [Source.hit(401, genres: [18])]])
        let expiry = window.probe.now.addingTimeInterval(60)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: expiry, usableUntil: expiry)
        let neutral = stored.value(for: window.source.calls[0].request)
        #expect(neutral.shelf.results == first)
        window.source.send(.cached(neutral, revalidating: false), call: 0, finish: true)
        try await dataSafetyEventually("Initial ordering for Jan.") { window.completed.contains(0) }
        #expect(window.cards.first == 301)
        window.users.users = [MovieTasteClubFixture.generous]
        window.load()
        try await dataSafetyEventually("Mira's best candidate was outside the neutral preview.") {
            window.completed.contains(1)
        }
        #expect(window.cards.first == 401)
        #expect(window.cards.count == 12)
        #expect(window.clubRow?.value?.unfilteredResponse?.results.count == 13)
        #expect(window.clubRow?.value?.rankedRecommendations?.first?.testedSources.first?.origin.seedID == 12)
        #expect(window.source.calls.count == 1)
    }

    @Test func independentResponseArrivingBeforeViewObserverSurvivesASeedChange() async throws {
        let window = try MovieSearchClubRaceFixture(allKinds: true)
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Start six independent rows.") { window.source.calls.count == 6 }
        let popular = try #require(window.source.calls.firstIndex { $0.kind == .popular })
        let original = try #require(window.source.calls.firstIndex { $0.kind == kind })
        try #require(window.movies.movies.map(\.tmdbId) == [11, 12, 13])
        window.movies.movies[2].watchedDate = Source.now.addingTimeInterval(2)
        let value = MovieDiscoveryProgressTestSupport.value(.popular, id: 401)
        window.source.send(.loaded(value), call: popular, finish: true)
        try await dataSafetyEventually("Popular may adopt the new filters without waiting for the view.") {
            window.model.discoveryStates[.popular]?.phase == .ready
        }
        #expect(window.cards.isEmpty)
        try window.reply(original)
        window.load()
        try await dataSafetyEventually("Only the club needs a different plan.") { window.source.calls.count == 7 }
        #expect(window.source.calls.last?.kind == kind)
        #expect(window.source.calls.last?.request.seedPlan.ids == [13, 11, 12])
        #expect(window.source.calls.filter { $0.kind == .popular }.count == 1)
        #expect(window.model.discoveryStates[.popular]?.value == value)
        #expect(window.cards.isEmpty)
    }
}
