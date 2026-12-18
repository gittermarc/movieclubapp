import Foundation
import Testing
@testable import filmfreaks

extension ContentMovieSortingSnapshotTests {
    private typealias Example = ContentBacklogClubExample
    private typealias Club = MovieTasteClubFixture

    @Test func unknownIsAlwaysBetweenPositiveAndNegativeForAllSixBaseOrders() throws {
        let positive = Example.film(21, "C", genre: 28)
        let negative = Example.film(22, "A", genre: 18)
        let unknown = Example.film(23, "B")
        let films = [positive, negative, unknown]
        let orders = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
        for order in orders {
            var source = films
            for (position, index) in order.enumerated() {
                source[index].addedAt = Club.date.addingTimeInterval(Double(position))
            }
            let standard = Example.build(source, enabled: false, sort: .addedOldest)
            let expected = order.map { films[$0].id }
            #expect(standard.backlogItems.map(\.movieId) == expected)
            let ranked = Example.build(source, sort: .addedOldest)
            let rows = ranked.backlogItems
            try #require(rows.map(\.movieId) == [positive.id, unknown.id, negative.id])
            let high = try #require(rows[0].clubMatch)
            let low = try #require(rows[2].clubMatch)
            #expect(abs(high.score - 1.0 / 18) < 1e-12)
            #expect(rows[1].clubMatch == nil)
            #expect(abs(low.score + 1.0 / 18) < 1e-12)
            #expect(low.reason == nil)
        }
    }

    @Test func conflictingTasteIsDampedAndExactCancellationHasNoPriority() throws {
        func history(_ miraHigh: Int, _ miraLow: Int) -> [Movie] {
            [Club.film(11, [Club.row(51, Club.strict, 9), Club.row(52, Club.generous, miraLow)]),
             Club.film(12, [Club.row(53, Club.strict, 1), Club.row(54, Club.generous, miraHigh)], genre: 18)]
        }
        let unknown = Example.film(21, "A")
        let divided = Example.film(22, "B", genre: 28)
        let backlog = [unknown, divided]
        let ranked = Example.build(backlog, watched: history(7, 3), selected: Club.generous)
        #expect(ranked.backlogItems.map(\.movieId) == [divided.id, unknown.id])
        let match = try #require(ranked.backlogItems.first?.clubMatch)
        // Deviations +4 and -2. Mean after damping and normalization is
        // 1/36. Two voters give 2/3 support and disagreement halves that.
        #expect(abs(match.score - 1.0 / 108) < 1e-12)
        #expect(match.reason?.contains("auseinander") == true)

        let balanced = Example.build(backlog, watched: history(9, 1))
        #expect(balanced.backlogItems.map(\.movieId) == [unknown.id, divided.id])
        #expect(!balanced.backlogHasEvidence)
        let tie = try #require(balanced.backlogItems.last?.clubMatch)
        #expect(tie.score == 0)
        #expect(tie.reason?.contains("auseinander") == true)
    }

    @Test func equalTitlesAndTMDbIDsKeepBothUUIDsForSelectionAndSwipe() throws {
        var first = Example.film(21, "Echo", genre: 18)
        var second = Example.film(22, "Echo", genre: 28)
        first.tmdbId = 11
        second.tmdbId = 11
        let backlog = [first, second]
        let rows = Example.build(backlog).backlogItems
        try #require(rows.map(\.movieId) == [second.id, first.id])
        #expect(rows[0].clubMatch?.reason?.contains("Action") == true)
        #expect(rows[1].clubMatch?.reason == nil)
        let context = Example.context
        let selection = AppMovieSelection(movieID: rows[0].movieId, context: context)
        let resolved = MovieLibrarySelectionResolver.resolve(
            selection, context: context, watchedMovies: Example.history, backlogMovies: backlog
        )
        #expect(resolved?.movie.id == second.id)
        #expect(resolved?.isBacklog == true)
        let swipe = ContentMovieSourceLookup.deleteConfirmation(
            for: IndexSet(integer: 0), items: rows, movies: backlog, isBacklog: true
        )
        #expect(swipe?.movieIds == [second.id])
        #expect(swipe?.isBacklog == true)
        #expect(backlog.map(\.id) == [first.id, second.id])
    }

    @Test func missingOwnRatingFilterKeepsItsStatusesAndNeverRestrictsBacklog() {
        let watched = Example.history + [Club.film(13, [], genre: 80)]
        let backlog = [Example.film(21, "A"), Example.film(22, "B", genre: 28)]
        let ranked = Example.build(backlog, watched: watched, selected: Club.strict,
                                   personalFilter: .missingOwnRating)
        #expect(ranked.watchedItems.map(\.movieId) == [Club.id(13)])
        #expect(ranked.watchedItems.first?.ownRatingStatus == .missing)
        #expect(ranked.backlogItems.map(\.movieId) == [Club.id(22), Club.id(21)])
        #expect(ranked.backlogItems.allSatisfy { $0.ownRatingStatus == .unavailable })
    }
}
