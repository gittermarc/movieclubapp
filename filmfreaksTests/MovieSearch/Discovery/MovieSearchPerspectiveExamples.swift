import Foundation
import Testing
@testable import filmfreaks

/// Two identical public seeds. Only the local action and drama films
/// distinguish Jan's and Mira's preferences. No metadata lookup is possible.
@MainActor
enum MovieSearchPerspectiveExamples {
    typealias Club = MovieTasteClubFixture
    static let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    static var sharedPlan: [Movie] {
        let first = Club.film(11, [Club.row(51, Club.strict, 9), Club.row(52, Club.generous, 9)], genre: 35)
        var second = Club.film(12, [Club.row(53, Club.strict, 9), Club.row(54, Club.generous, 9)], genre: 35)
        second.watchedDate = nil
        var action = Club.film(14, [Club.row(55, Club.strict, 9), Club.row(56, Club.generous, 1)])
        action.tmdbId = nil
        var drama = Club.film(15, [Club.row(57, Club.strict, 1), Club.row(58, Club.generous, 9)], genre: 18)
        drama.tmdbId = nil
        return [first, second, action, drama]
    }

    static func prepare(_ movies: MovieStore, _ users: UserStore) {
        movies.movies = sharedPlan
        users.users = [Club.strict, Club.generous]
        users.selectedUser = Club.generous
    }

    static func item(_ model: MovieSearchViewModel, id: Int) throws -> MovieSearchDiscoveryItem {
        let row = try #require(model.discoveryRows.first { $0.kind == kind })
        let movie = try #require(row.shelf.results.first { $0.id == id })
        return MovieSearchDiscoveryItem(movie, row: row, club: model.clubCards)
    }

    static func select(_ perspective: MovieRecommendationPerspective,
                       model: MovieSearchViewModel, collection: MovieSearchCollection) throws {
        let previous = try #require(model.clubCards)
        let accepted = model.selectPerspective(perspective, from: previous, context: collection.actionContext)
        try #require(accepted)
        #expect(model.perspective == perspective)
    }

    static func choose(_ perspective: MovieRecommendationPerspective,
                       in window: MovieSearchClubTestWindow) async throws {
        try select(perspective, model: window.model, collection: window.collection)
        await window.load(kind: kind)
    }
}
