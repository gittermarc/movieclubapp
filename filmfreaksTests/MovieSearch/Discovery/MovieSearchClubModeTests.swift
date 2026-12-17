import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubModeTests {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Window = MovieSearchClubRaceFixture
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    @Test func bothChoicesReuseOneScoringPassAndRestoreTheExactRow() async throws {
        let window = try Window()
        defer { window.cleanup() }
        window.users.users = [MovieTasteClubFixture.quiet]
        window.load()
        try await dataSafetyEventually("Wait for the only subscription.") { window.source.calls.count == 1 }
        let response = try MovieRecommendationFixture.response([
            [Source.hit(201, genres: [28]), Source.hit(202, genres: [28]), Source.hit(203, genres: [18])]
        ])
        let fresh = Source.now.addingTimeInterval(10)
        let expires = Source.now.addingTimeInterval(60)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: fresh, usableUntil: expires)
        let publicValue = stored.value(for: window.source.calls[0].request)
        #expect(publicValue.exploration == nil)
        window.source.send(.loaded(publicValue), call: 0, finish: true)
        try await dataSafetyEventually("Initial ranking finished.") { window.completed.contains(0) }
        let initial = try #require(window.clubRow)
        let context = window.collection.actionContext
        #expect(window.cards == [201, 202, 203])
        window.model.discoveryScrollPositionID = kind.rawValue
        window.model.shelfScrollPositionIDs[kind.rawValue] = 202
        window.model.toggleClubMode(from: .standard, context: context)
        let varied = try #require(window.clubRow)
        #expect(window.cards == [201, 203, 202])
        #expect(varied.value?.rankedRecommendations?.map(\.result.id) == window.cards)
        let promoted = try #require(varied.shelf.results.dropFirst().first)
        let reason = MovieSearchDiscoveryItem(promoted, row: varied, club: window.model.clubCards)
        #expect(reason.explanation?.details == ["Für mehr Abwechslung steht dieser Film weiter vorn."])
        #expect(window.model.shelfScrollPositionIDs[kind.rawValue] == 202)
        #expect(window.model.discoveryScrollPositionID == kind.rawValue)
        #expect(varied.value?.freshUntil == fresh && varied.value?.usableUntil == expires)
        window.model.toggleClubMode(from: .explore, context: context)
        #expect(window.clubRow == initial)
        window.model.toggleClubMode(from: .standard, context: context)
        window.probe.now = fresh.addingTimeInterval(1)
        #expect(window.clubRow?.shelf.freshness == .stale)
        #expect(window.clubRow?.value?.unfilteredResponse == response)
        window.probe.now = expires.addingTimeInterval(1)
        #expect(window.cards.isEmpty)
        #expect(window.source.calls.count == 1)
        #expect(window.probe.memberships.count == 1)
    }

    @Test func modeIsLocalToOneWindowAndExpiresWithTheFullActivation() async throws {
        let first = try Window()
        defer { first.cleanup() }
        let second = try Window()
        defer { second.cleanup() }
        first.load()
        try await dataSafetyEventually("The club is loading.") { first.source.calls.count == 1 }
        let context = first.collection.actionContext
        first.model.toggleClubMode(from: .standard, context: context)
        first.source.send(.failed(kind, message: "Offline", fallback: nil), call: 0, finish: true)
        try await dataSafetyEventually("No automatic retry.") { first.completed.contains(0) }
        #expect(first.model.clubMode == .explore)
        #expect(second.model.clubMode == .standard)
        first.model.toggleClubMode(from: .explore, context: context)
        #expect(first.model.clubMode == .standard)
        #expect(first.clubRow?.canRetry == true)
        first.model.toggleClubMode(from: .standard, context: context)
        first.model.suspend()
        first.model.resume()
        #expect(first.model.clubMode == .explore)
        #expect(first.source.calls.count == 1)
        for id in ["kino-sued", MovieTasteClubFixture.group] {
            first.movies.activateGroup(id: id, name: nil, refresh: false)
            first.users.activate(context: first.movies.ratingWriteContext)
        }
        first.model.bindDiscovery(to: first.collection, defaults: first.resources.defaults)
        #expect(first.model.clubMode == .standard)
        #expect(first.collection.currentContext != context.writeContext)
    }

    @Test func confirmedEmptyStillAcceptsBothModeActionsWithoutFetching() async throws {
        let window = try Window()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Wait for the initial request.") { window.source.calls.count == 1 }
        let response = try MovieRecommendationFixture.response([[], [], []])
        let expires = Source.now.addingTimeInterval(90)
        let value = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: expires, usableUntil: expires).value(for: window.source.calls[0].request)
        window.source.send(.loaded(value), call: 0, finish: true)
        try await dataSafetyEventually("A completed empty response.") { window.completed.contains(0) }
        let context = window.collection.actionContext
        window.model.toggleClubMode(from: .standard, context: context)
        #expect(window.model.clubMode == .explore)
        #expect(window.clubRow?.phase == .empty)
        #expect(window.clubRow?.value?.exploration == nil)
        window.model.toggleClubMode(from: .explore, context: context)
        #expect(window.model.clubMode == .standard)
        #expect(window.source.calls.count == 1)
    }
}
