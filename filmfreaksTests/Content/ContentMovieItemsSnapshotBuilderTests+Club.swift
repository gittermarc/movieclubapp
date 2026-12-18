import Foundation
import Testing
@testable import filmfreaks

extension ContentMovieItemsSnapshotBuilderTests {
    private typealias Example = ContentBacklogClubExample
    private typealias Club = MovieTasteClubFixture

    @Test func eachLocalRoleCanExplainAnUnidentifiedFilmWithoutInventingFacts() throws {
        var directed = Example.film(21, "A")
        directed.directors = [Example.director, Example.director]
        var cast = Example.film(22, "B")
        cast.cast = [Example.actor]
        var keyword = Example.film(23, "C")
        keyword.keywordIds = [701, 701]
        keyword.keywords = ["Kein Nachweis"]
        var genre = Example.film(24, "D")
        genre.genres = ["Action"]
        var multiple = Example.film(25, "E", genre: 28)
        multiple.cast = [Example.actor]
        multiple.directors = [Example.director]
        multiple.keywordIds = [701]
        var unproven = Example.film(26, "F")
        unproven.genres = ["Actionkomödie"]
        unproven.cast = [CastMember(personId: -42, name: "Ben")]
        unproven.tmdbRating = 10
        let snapshot = Example.build([unproven, multiple, genre, keyword, cast, directed])
        let rows = snapshot.backlogItems
        #expect(rows.map(\.movieId) == [directed.id, cast.id, keyword.id, genre.id, multiple.id, unproven.id])
        #expect(rows.allSatisfy { $0.movie.tmdbId == nil })
        let expected = ["Regie", "Ben", "Schlagwort", "Action", "Ada"]
        for (row, fact) in zip(rows, expected) {
            let match = try #require(row.clubMatch)
            #expect(abs(match.score - 1.0 / 18) < 1e-12)
            let text = try #require(match.reason)
            #expect(text.contains(fact))
            #expect(!text.contains("Kein Nachweis"))
            #expect(!text.contains(Club.strict.name))
            #expect(!text.contains(Club.generous.name))
        }
        #expect(rows.last?.clubMatch == nil)
    }

    @Test func twoDistinctWatchedFilmsSupportThePluralButTwoReviewersOfOneFilmDoNot() throws {
        var film = Example.film(21, "Kino")
        film.directors = [Example.director]
        let single = Example.build([film])
        let first = try #require(single.backlogItems.first?.clubMatch?.reason)
        #expect(first.contains("Ada"))
        #expect(!first.contains("Mehrere"))
        var extra = Club.film(13, [Club.row(61, Club.strict, 8), Club.row(62, Club.generous, 8)])
        extra.directors = [Example.director]
        let two = Example.build([film], watched: Example.history + [extra])
        let plural = try #require(two.backlogItems.first?.clubMatch?.reason)
        #expect(plural.contains("Ada"))
        #expect(plural.contains("Mehrere"))
    }

    @Test func localEvidenceDoesNotInventPersonNamesOrReuseLegacyReviewerNames() throws {
        var local = Example.film(21, "Lokal")
        local.groupId = nil
        local.directors = [Example.director, CastMember(personId: 41, name: "Alex")]
        let accepted = Example.build([local])
        let reason = try #require(accepted.backlogItems.first?.clubMatch?.reason)
        #expect(reason.contains("Regie"))
        #expect(!reason.contains("Ada"))
        #expect(!reason.contains("Alex"))

        var legacy = Example.history
        legacy[0].ratings = [Club.row(81, nil, 9, name: Club.strict.name)]
        legacy[1].ratings = [Club.row(82, Club.strict, 1)]
        let namesake = User(id: Club.id(5), name: Club.strict.name)
        let ambiguous = Example.build([local], watched: legacy, members: [Club.strict, namesake])
        #expect(!ambiguous.backlogHasEvidence)
        #expect(ambiguous.backlogItems.first?.clubMatch == nil)
        let unique = Example.build([local], watched: legacy, members: [Club.strict])
        #expect(unique.backlogHasEvidence)
        #expect(unique.backlogItems.first?.clubMatch?.reason == reason)
    }

    @Test func hiddenDuplicatesAndForeignIdentitiesNeverAcquirePositiveEvidence() {
        let duplicate = Example.film(21, "A Nord", genre: 28)
        var hidden = duplicate
        hidden.title = "Nebenan"
        var foreign = Example.film(22, "B Nord", genre: 28)
        foreign.groupId = "kino-west"
        let moved = Example.film(23, "C Nord", genre: 28)
        let watched = Example.history + [Club.film(23, [])]
        let valid = Example.film(24, "Z Nord", genre: 28)
        let backlog = [duplicate, hidden, foreign, moved, valid]
        let visible = Example.build(backlog, watched: watched, search: "nord")
        #expect(visible.backlogItems.map(\.movieId) == [valid.id, duplicate.id, foreign.id, moved.id])
        #expect(visible.backlogItems.first?.clubMatch?.reason != nil)
        #expect(visible.backlogItems.dropFirst().allSatisfy { $0.clubMatch == nil })
        let all = Example.build(backlog, watched: watched)
        #expect(all.backlogItems.count == backlog.count)
        let duplicates = all.backlogItems.filter { $0.movieId == duplicate.id }
        #expect(duplicates.map(\.movie.title) == ["A Nord", "Nebenan"])
        #expect(duplicates.allSatisfy { $0.clubMatch == nil })
    }

    @Test func legacyRowsCannotCarryEvidenceAcrossMismatchedSnapshots() {
        let taste = ContentBacklogTaste(scope: Example.scope, memberGroupID: Club.group, members: Club.members)
        var local = Example.film(21, "Lokal", genre: 28)
        local.groupId = nil
        let next = MovieRatingWriteContext(groupId: Club.group, activationID: Club.id(8))
        for context in [
            ContentPersonalRatingContext(groupId: Club.group, userGroupId: Club.group, selectedUser: nil,
                                         members: Club.members, writeContext: next),
            ContentPersonalRatingContext(groupId: Club.group, userGroupId: Club.group, selectedUser: nil,
                                         members: [Club.quiet], writeContext: Example.context)
        ] {
            let result = ContentMovieItemsSnapshotBuilder.build(
                input: .init(watchedMovies: Example.history, backlogMovies: [local],
                             watchedSearchText: "", backlogSearchText: "", filterByUser: nil,
                             sort: .dateNewest, ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false,
                             personalContext: context, backlogTaste: taste),
                searchIndex: MovieSearchIndexCache(locale: Locale(identifier: "de_DE"))
            )
            #expect(result.backlogItems.map(\.id) == [local.id])
            #expect(result.backlogItems.first?.clubMatch == nil)
            #expect(!result.backlogHasEvidence)
        }
    }

    @Test func invalidOrInsufficientHistoryPreservesEveryRowWithoutReasons() {
        let a = Example.film(21, "A")
        let b = Example.film(22, "B", genre: 28)
        let backlog = [b, a]
        var mixed = Example.history
        mixed[0].groupId = "kino-west"
        let snapshots = [
            Example.build(backlog, watched: []),
            Example.build(backlog, watched: [Example.history[0]]),
            Example.build(backlog, watched: mixed),
            Example.build(backlog, members: []),
            Example.build(backlog, members: [Club.quiet]),
            Example.build(backlog, memberGroupID: "kino-west"),
            Example.build(backlog, available: false)
        ]
        for snapshot in snapshots {
            #expect(snapshot.backlogItems.map(\.movieId) == [a.id, b.id])
            #expect(snapshot.backlogItems.allSatisfy { $0.clubMatch == nil })
            #expect(!snapshot.backlogHasEvidence)
            #expect(snapshot.backlogEmptyState == nil)
        }
    }
}
