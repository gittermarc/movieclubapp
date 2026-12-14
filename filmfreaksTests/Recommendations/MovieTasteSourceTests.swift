import Foundation
import Testing
@testable import filmfreaks

struct MovieTasteSourceTests {
    private typealias Club = MovieTasteClubFixture

    @Test func watchedScopeRejectsDuplicatesBacklogAndForeignMovies() throws {
        let row = Club.row(70, Club.strict, 9)
        var historical = Club.film(20, [row])
        historical.groupId = nil
        let duplicate = Club.film(21, [row])
        let bothLists = Club.film(22, [row])
        var foreign = Club.film(23, [row])
        foreign.groupId = "kino-sued"
        let other = Club.film(24, [row])
        var ambiguous = other
        ambiguous.groupId = "kino-sued"
        let backlog = Club.film(25, [row])
        var sameExternalID = Club.film(26, [row])
        sameExternalID.tmdbId = historical.tmdbId
        let input = try Club.input(
            [historical, duplicate, bothLists, foreign, other, ambiguous, duplicate, sameExternalID],
            backlog: [backlog, bothLists]
        )
        #expect(Set(input.films.keys) == [historical.id, sameExternalID.id])
        let sameID = User(id: Club.strict.id, name: "Jan II")
        let repeated = try Club.input([historical], users: [Club.strict, sameID])
        #expect(repeated.memberIDs.isEmpty)
        #expect(repeated.films.isEmpty)
    }

    @Test func newGroupWithSameNamesDoesNotInheritOldReviews() throws {
        let newJan = User(id: Club.id(8), name: "Jan")
        let old = Club.film(20, [Club.row(70, nil, 9, name: "Jan")])
        var current = Club.film(21, [Club.row(71, Club.strict, 10)])
        current.groupId = "kino-sued"
        let input = try Club.input([old, current], users: [newJan], groupID: "kino-sued")
        #expect(input.films.isEmpty)
        let scope = MovieTasteScope(
            context: .init(groupId: nil, activationID: Club.id(6)), memberActivationID: Club.id(7)
        )
        let wrong = MovieTasteSource(scope: scope, memberGroupID: "default",
                                     watched: [], backlog: [], members: [newJan])
        #expect(wrong == nil)
        var namedDefault = old
        namedDefault.groupId = "default"
        let local = try Club.input([namedDefault], groupID: nil)
        #expect(local.films.isEmpty)
        var canonical = old
        canonical.groupId = Club.id(9).uuidString.lowercased()
        let matching = try Club.input([canonical], groupID: " \(Club.id(9).uuidString) ")
        #expect(matching.films.count == 1)
    }

    @Test func displayAndCommentDataCannotChangeTasteOrSupplyNumbers() throws {
        let first = try Club.input(Club.history)
        var changed = Club.history
        for index in changed.indices {
            changed[index].suggestedBy = Club.quiet.name
            changed[index].tmdbRating = 10
            changed[index].addedAt = Club.date
            changed[index].title = "Action und Humor"
            changed[index].ratings[0].comment = "Sehr spannend"
        }
        var noRatings = Club.film(30, [])
        noRatings.suggestedBy = Club.quiet.name
        noRatings.tmdbRating = 9.9
        changed.append(noRatings)
        let second = try Club.input(Array(changed.reversed()), users: Array(Club.members.reversed()))
        #expect(first == second)
        let original = MovieTasteCalculator.calculate(first, for: .club)
        let reordered = MovieTasteCalculator.calculate(second, for: .club)
        #expect(original == reordered)
    }
}
