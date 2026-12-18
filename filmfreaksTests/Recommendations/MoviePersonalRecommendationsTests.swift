import Foundation
import Testing
@testable import filmfreaks

struct MoviePersonalRecommendationsTests {
    private typealias Club = MovieTasteClubFixture

    @Test func onlyTheChosenMembersNumbersSupplySeedsAndTheCompleteBaseline() throws {
        let source = try Club.source(Club.history)
        let jan = try #require(source.personalRecommendations(for: Club.strict.id))
        let mira = try #require(source.personalRecommendations(for: Club.generous.id))
        let lea = try #require(source.personalRecommendations(for: Club.frequent.id))
        let noa = try #require(source.personalRecommendations(for: Club.quiet.id))

        #expect(jan.plan == .empty)
        #expect(jan.input.films.count == 2)
        #expect(noa.plan == .empty)
        #expect(noa.input.films[Club.id(11)]?.contributions[Club.quiet.id]?.source == .unscored)
        // Mira's three stars are 10 despite somebody else's low verdict.
        #expect(mira.plan.ids == [12, 11])
        #expect(mira.input.films[Club.id(12)]?.contributions[Club.generous.id]?.value == 10)
        #expect(lea.plan.ids == [11, 15, 13])
        #expect(lea.plan.titles == ["Testfilm 11", "Testfilm 15", "Testfilm 13"])
        #expect(lea.input.memberIDs == [Club.frequent.id])
        #expect(lea.input.films.values.allSatisfy { Set($0.contributions.keys) == [Club.frequent.id] })
        let result = MovieTasteCalculator.calculate(lea.input, for: .member(Club.frequent.id))
        // (9 + 3 + 7 + 5 + 8 + 4) / 6, including the three non-seeds.
        #expect(result.profiles[Club.frequent.id]?.meanScore == 6)
        #expect(result.features[.genre(28)]?.audienceCount == 1)
    }

    @Test func currentIdentityAndWinningTextTakePrecedenceOverNamesAndOldNumbers() throws {
        let jan = Club.strict
        let namesake = User(id: Club.id(8), name: " JAN ")
        let legacy = Club.film(20, [Club.row(60, nil, 10, name: "Jan")])
        let other = Club.film(21, [Club.row(61, namesake, 10)])
        let edited = Club.film(22, [
            Club.row(62, jan, 10), Club.row(63, jan, nil, comment: "Text", updated: Club.date)
        ])
        let renamed = Club.film(23, [Club.row(64, jan, 7, name: "Alter Name")])
        let source = try Club.source([legacy, other, edited, renamed], users: [jan, namesake])
        let personal = try #require(source.personalRecommendations(for: jan.id))
        #expect(personal.plan.ids == [23])
        #expect(Set(personal.input.films.keys) == [edited.id, renamed.id])
        #expect(personal.input.films[edited.id]?.contributions[jan.id]?.ratingID == Club.id(63))
        let result = MovieTasteCalculator.calculate(personal.input, for: .member(jan.id))
        #expect(result.profiles[jan.id]?.numericFilmCount == 1)
        #expect(result.features.isEmpty)
        #expect(source.personalRecommendations(for: Club.quiet.id) == nil)
        let duplicate = try Club.source([renamed], users: [jan, jan])
        #expect(duplicate.personalRecommendations(for: jan.id) == nil)
    }

    @Test func invalidPublicIDsAndFilmsOutsideThePublishedScopeCannotFillAPersonalPlan() throws {
        let jan = Club.strict
        let good = Club.row(80, jan, 10)
        var missing = Club.film(20, [good])
        missing.tmdbId = nil
        var invalid = Club.film(21, [good])
        invalid.tmdbId = -1
        let duplicate = Club.film(22, [good])
        var foreign = Club.film(23, [good])
        foreign.groupId = "kino-sued"
        let backlog = Club.film(24, [good])
        let low = Club.film(25, [Club.row(81, jan, 6, scores: [.humor: 3])])
        let outOfScale = Club.film(26, [Club.row(82, jan, 11)])
        let watched = [missing, invalid, duplicate, duplicate, foreign, backlog, low, outOfScale]
        let source = try Club.source(watched, backlog: [backlog])
        let personal = try #require(source.personalRecommendations(for: jan.id))
        #expect(personal.plan == .empty)
        #expect(Set(personal.input.films.keys) == [missing.id, invalid.id, low.id, outOfScale.id])
        #expect(personal.input.films[low.id]?.contributions[jan.id]?.value == 6)
    }

    @Test func knownDateStableIDsAndTheBestDistinctTitlesDefineTheCutoff() throws {
        let member = Club.frequent
        func film(_ local: UInt8, _ external: Int, _ date: Date?, _ score: Int = 9) -> Movie {
            var value = Club.film(local, [Club.row(local + 50, member, score)])
            value.watchedDate = date
            value.tmdbId = external
            return value
        }
        let watched = [
            film(20, 1, nil), film(21, 33, Club.date.addingTimeInterval(-1)),
            film(22, 46, Club.date), film(23, 45, Club.date),
            film(24, 99, nil, 8), film(25, 99, nil, 10), film(26, 99, nil, 10)
        ]
        for movies in [watched, Array(watched.reversed())] {
            let source = try Club.source(movies)
            let personal = try #require(source.personalRecommendations(for: member.id))
            #expect(personal.plan.ids == [99, 45, 46])
            #expect(personal.plan.titles == ["Testfilm 25", "Testfilm 23", "Testfilm 22"])
            let request = MovieDiscoveryRequest(existingWatched: movies, existingBacklog: [],
                localWatchedKeys: [], localBacklogKeys: [], regionCode: nil, seedPlan: personal.plan)
            // Three local films share ID 99. Their public call is valid,
            // but no unique film may lend its score to this source.
            #expect(MovieRecommendationSeeds(request).localIDs == [45: Club.id(23), 46: Club.id(22)])
        }
    }
}
