import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchPersonalRefreshTests {
    private typealias Example = MovieSearchPerspectiveExamples
    private typealias Club = MovieTasteClubFixture

    @Test func repairLeavesOnlyThePersonalExplanationAndAWayBack() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        await window.load()
        try await Example.choose(.personal, in: window)
        let model = window.model
        let first = try Example.item(model, id: 202)
        let context = window.collection.actionContext
        let popular = try #require(model.discoveryStates[.popular])

        window.movies.isRepairingMovieCache = true
        #expect(!model.acceptsCard(first, action: .detail, context: context))
        await window.load()
        #expect(model.perspective == .personal)
        #expect(model.clubCards?.personalIssue == .missingProfile)
        #expect(window.row?.phase == .empty)
        #expect(window.ranked.isEmpty)
        try await Example.choose(.club, in: window)
        #expect(window.row == nil)
        #expect(model.discoveryStates[.popular] == popular)
        window.movies.isRepairingMovieCache = false
        await window.load()
        #expect(model.perspective == .club)
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(transport.calls == [11, 12])
        #expect(transport.popularCalls == 1)
    }

    @Test func changingOnlyLocalRatingsKeepsThePublicPoolAndRejectsItsOldCard() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        await window.load()
        try await Example.choose(.personal, in: window)
        let model = window.model
        let old = try Example.item(model, id: 202)
        let context = window.collection.actionContext
        let value = try #require(window.row?.value)
        #expect(window.ranked.map(\.result.id) == [202, 201])
        try #require(window.movies.movies.map(\.tmdbId) == [11, 12, nil, nil])
        window.movies.movies[2].ratings = [Club.row(60, Club.generous, 9)]
        window.movies.movies[3].ratings = [Club.row(61, Club.generous, 1)]
        #expect(!model.acceptsCard(old, action: .similar, context: context))
        await window.load()
        #expect(model.perspective == .personal)
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(window.row?.value?.unfilteredResponse == value.unfilteredResponse)
        #expect(window.row?.value?.freshUntil == value.freshUntil)
        #expect(!model.acceptsCard(old, action: .similar, context: context))
        let updated = try Example.item(model, id: 202)
        #expect(model.acceptsCard(updated, action: .similar, context: context))
        #expect(transport.plans == [[11, 12]])
    }
}
