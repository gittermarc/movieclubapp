import Foundation
import Testing
@testable import filmfreaks

struct MovieTasteOwnershipTests {
    private typealias Club = MovieTasteClubFixture

    @Test func identifiedReviewSurvivesRenameAndTakesPriorityOverANewerLegacyScore() throws {
        let jan = Club.strict
        let original = Club.row(70, jan, 4, name: "Jan vor der Umbenennung")
        let legacy = Club.row(71, nil, 9, name: " JAN ", updated: Club.date)
        let foreign = Club.row(72, User(id: Club.id(99), name: "Jan"), 10)
        let input = try Club.input([
            Club.film(20, [legacy, original]), Club.film(21, [foreign]),
            Club.film(22, [legacy]), Club.film(23, [legacy, Club.row(73, nil, 2, name: "jan")]),
            Club.film(24, [Club.row(74, nil, 5, name: " \n")])
        ])
        let result = MovieTasteCalculator.calculate(input, for: .member(jan.id))
        let profile = try #require(result.profiles[jan.id])
        #expect(Set(profile.films.keys) == [Club.id(20), Club.id(22)])
        #expect(profile.films[Club.id(20)]?.contribution.ownership == .reviewerID)
        #expect(profile.films[Club.id(20)]?.contribution.value == 4)
        #expect(profile.films[Club.id(22)]?.contribution.ownership == .uniqueLegacyName)
        #expect(profile.meanScore == 6.5)
    }

    @Test func subsetCannotInheritLegacyVotesFromAnExcludedNamesake() throws {
        let jan = Club.strict
        let other = User(id: Club.id(9), name: "  JAN\n")
        let legacy = Club.row(70, nil, 9, name: "Jan")
        let identified = Club.row(71, jan, 4)
        for users in [[jan, other], [other, jan]] {
            let input = try Club.input([Club.film(21, [legacy]), Club.film(22, [identified])], users: users)
            let result = MovieTasteCalculator.calculate(input, for: .subset([jan.id]))
            let profile = try #require(result.profiles[jan.id])
            #expect(profile.films.count == 1)
            #expect(profile.meanScore == 4)
            #expect(profile.films[Club.id(21)] == nil)
        }
    }

    @Test @MainActor func mergeKeyAloneIsNeitherMembershipNorUniqueOwnership() throws {
        let legacy = Club.row(70, nil, 8, name: "Jan")
        let key = MovieRatingCloudMerge.reviewerID(legacy, groupId: Club.group)
        let migrated = User(id: key, name: "Jan")
        var stored = legacy
        stored.reviewerId = key
        let films = [Club.film(21, [legacy]), Club.film(22, [stored])]
        let both = try Club.input(films, users: [migrated, Club.strict])
        let only = MovieTasteCalculator.calculate(both, for: .subset([key]))
        #expect(only.membersWithNumbers.isEmpty)
        let foreign = try Club.input([films[1]], users: [Club.strict])
        #expect(foreign.films.isEmpty)
        let unique = try Club.input([films[1]], users: [migrated])
        #expect(unique.films[Club.id(22)]?.contributions[key]?.ownership == .uniqueLegacyName)
        let renamed = try Club.input([films[1]], users: [User(id: key, name: "Jens")])
        #expect(renamed.films.isEmpty)
    }

    @Test func equivalentNamesWithDifferentUTF8KeysStayAmbiguousInEitherFilmOrder() throws {
        let composed = "Zoë"
        let decomposed = "Zoe\u{308}"
        let a = User(id: StableID.deterministicUUID(forName: composed, groupId: Club.group), name: composed)
        let b = User(id: StableID.deterministicUUID(forName: decomposed, groupId: Club.group), name: decomposed)
        let first = Club.film(25, [Club.row(75, a, 9)])
        let second = Club.film(26, [Club.row(76, b, 5)])
        let forward = try Club.input([first, second], users: [a, b])
        let reverse = try Club.input([second, first], users: [b, a])
        #expect(forward.films.isEmpty)
        #expect(forward == reverse)
    }

    @Test func newestIdentifiedContributionWinsBeforeAnyNumericFilter() throws {
        let jan = Club.strict
        let undated = Club.row(70, jan, 6)
        let dated = Club.row(71, jan, 4, scores: [.music: 3], updated: Club.date)
        let equal = Club.row(72, jan, 2, updated: Club.date)
        let text = Club.row(73, jan, nil, comment: "Ersetzt", updated: Club.date.addingTimeInterval(1))
        let empty = Club.row(74, jan, nil, scores: [.music: 0])
        let input = try Club.input([
            Club.film(21, [dated, text]), Club.film(22, [text, dated]),
            Club.film(23, [dated, equal]), Club.film(24, [equal, dated]),
            Club.film(25, [undated, empty]), Club.film(26, [empty, undated]),
            Club.film(27, [undated, dated]), Club.film(28, [dated, undated])
        ])
        let result = MovieTasteCalculator.calculate(input, for: .member(jan.id))
        let janProfile = try #require(result.profiles[jan.id])
        let rows = janProfile.films
        #expect(rows.count == 8)
        #expect(janProfile.numericFilmCount == 5)
        #expect(janProfile.meanScore == 4)
        #expect(rows[Club.id(21)]?.contribution.ratingID == text.id)
        #expect(rows[Club.id(22)]?.contribution.source == .unscored)
        #expect(rows[Club.id(23)]?.contribution.ratingID == equal.id)
        #expect(rows[Club.id(24)]?.contribution.ratingID == dated.id)
        #expect(rows[Club.id(25)]?.contribution.ratingID == empty.id)
        #expect(rows[Club.id(26)]?.contribution.ratingID == undated.id)
        #expect(rows[Club.id(27)]?.contribution.ratingID == dated.id)
        #expect(rows[Club.id(28)]?.contribution.ratingID == dated.id)
        #expect(janProfile.criteria[.music]?.count == 3)
        #expect(janProfile.affinities[.genre(28)]?.movieIDs.count == 5)
    }
}
