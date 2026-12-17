import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchDiscoveryItemTests {
    private typealias Source = MovieDiscoveryOriginFixture

    @Test func oneFilmHasEvidenceOnlyInsideItsOwnRowAndOnlyForItsExactID() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        await window.load()
        let row = try #require(window.row)
        let movie = try #require(row.shelf.results.first)
        let second = try #require(row.shelf.results.last)
        let cards = try #require(window.model.clubCards)
        let first = MovieSearchDiscoveryItem(movie, row: row, club: cards)
        let other = MovieSearchDiscoveryItem(second, row: row, club: cards)
        #expect(first.explanation?.summary == "TMDb empfiehlt den Film zu „Testfilm 11“")
        #expect(other.explanation?.summary == "TMDb empfiehlt den Film zu „Testfilm 12“")
        let value = try #require(row.value)
        var popular = MovieDiscoveryShelfState(kind: .popular, subtitle: nil)
        popular.apply(.loaded(MovieDiscoveryShelfValue(
            shelf: MovieDiscoveryShelf(kind: .popular, results: [movie]),
            freshUntil: value.freshUntil, usableUntil: value.usableUntil,
            rankedRecommendations: value.rankedRecommendations)), at: transport.clock.date)
        let duplicate = MovieSearchDiscoveryItem(movie, row: popular, club: cards)
        #expect(duplicate.club == nil)
        #expect(duplicate.explanation == nil)

        var wrong = row
        let last = try #require(value.rankedRecommendations?.last)
        wrong.value = MovieDiscoveryShelfValue(shelf: value.shelf, freshUntil: value.freshUntil,
            usableUntil: value.usableUntil, rankedRecommendations: [last])
        let unverified = MovieSearchDiscoveryItem(movie, row: wrong, club: cards)
        #expect(unverified.explanation?.summary == "Ein Vorschlag von TMDb")
        #expect(unverified.explanation?.details.isEmpty == true)
    }

    @Test func oldMenuCannotActAfterModeProfileOrMembershipChanges() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        await window.load()
        let model = window.model
        let context = window.collection.actionContext
        let row = try #require(window.row)
        let movie = try #require(row.shelf.results.first)
        let card = MovieSearchDiscoveryItem(movie, row: row, club: model.clubCards)
        let popular = try #require(model.discoveryRows.first { $0.kind == .popular })
        let other = try #require(popular.shelf.results.first)
        let ordinary = MovieSearchDiscoveryItem(other, row: popular, club: model.clubCards)
        #expect(model.acceptsCard(ordinary, action: .detail, context: context))
        #expect(!model.acceptsCard(ordinary, action: .similar, context: context))
        #expect(model.acceptsCard(card, action: .similar, context: context))
        model.toggleClubMode(from: .standard, context: context)
        #expect(!model.acceptsCard(card, action: .similar, context: context))
        model.toggleClubMode(from: .explore, context: context)
        window.users.selectedUser = MovieTasteClubFixture.strict
        window.users.selectedUser = MovieTasteClubFixture.quiet
        #expect(!model.acceptsCard(card, action: .similar, context: context))
        model.toggleClubMode(from: .standard, context: context)
        #expect(model.clubMode == .standard)

        await window.load()
        let active = window.collection.actionContext
        let current = MovieSearchDiscoveryItem(movie, row: row, club: model.clubCards)
        #expect(model.acceptsCard(current, action: .backlog, context: active))
        window.movies.backlogMovies = [MovieSearchMapper.convertToMovie(movie)]
        for action in [MovieSearchDiscoveryAction.detail, .similar, .backlog, .watched] {
            #expect(!model.acceptsCard(current, action: action, context: active))
        }
        await window.load()
        #expect(window.row?.shelf.results.map(\.id) == [202])
        #expect(!model.acceptsCard(current, action: .similar, context: active))
        #expect(transport.calls == [11, 12, 13])
    }

    @Test func retryablePartialResultCannotGrantAnActionPastItsDeadline() async throws {
        let transport = MovieSearchClubTestTransport()
        transport.failingSeeds = [13]
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        await window.load()
        let context = window.collection.actionContext
        let model = window.model
        let row = try #require(window.row)
        let movie = try #require(row.shelf.results.first)
        let expiration = try #require(row.value?.usableUntil)
        model.toggleClubMode(from: .standard, context: context)
        let item = MovieSearchDiscoveryItem(movie, row: row, club: model.clubCards)
        #expect(window.row?.phase == .partial)
        #expect(window.row?.errorMessage == row.errorMessage)
        #expect(window.row?.value?.exploration == nil)
        transport.clock.date = expiration
        #expect(model.acceptsCard(item, action: .similar, context: context))
        transport.clock.date = expiration.addingTimeInterval(1)
        #expect(!model.acceptsCard(item, action: .similar, context: context))
        #expect(window.row?.phase == .failed)
        #expect(transport.subscriptions == [Source.kind])
    }
}
