import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewClubRankingTests {
    private typealias Club = YearInReviewHistory

    @Test func fiveWayTiesRetainTheirSizeAndThreeStableExamplesInEitherFilmOrder() throws {
        let d = User(id: Club.id(6), name: "D")
        let e = User(id: Club.id(7), name: "E")
        let roster = [e, Club.b, d, Club.c, Club.a]
        // Five distinct months and genres. Each member rates twice.
        // Every film has two votes, mean 7 and population deviation 1.
        let films = [
            Club.film(34, "Z", Club.instant("2026-03-01T12:00:00Z"),
                      [Club.row(80, Club.a, 6), Club.row(81, Club.b, 8)], genre: "Thriller"),
            Club.film(30, "Y", Club.instant("2026-09-01T12:00:00Z"),
                      [Club.row(82, Club.b, 6), Club.row(83, Club.c, 8)], genre: "Drama"),
            Club.film(31, "X", Club.instant("2026-07-01T12:00:00Z"),
                      [Club.row(84, Club.c, 6), Club.row(85, d, 8)], genre: "Action"),
            Club.film(33, "W", Club.instant("2026-01-01T12:00:00Z"),
                      [Club.row(86, d, 6), Club.row(87, e, 8)], genre: "Komödie"),
            Club.film(32, "V", Club.instant("2026-05-01T12:00:00Z"),
                      [Club.row(88, e, 6), Club.row(89, Club.a, 8)], genre: "Abenteuer")
        ]
        let source = try Club.source(films, members: roster)
        let reversed = try Club.source(Array(films.reversed()), members: Array(roster.reversed()))
        let report = try #require(YearInReviewClubCalculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026))
        let other = try #require(YearInReviewClubCalculator.calculate(
            index: reversed.index(calendar: Club.calendar), year: 2026))
        #expect(report == other)
        #expect(report.busiestMonths.count == 5)
        #expect(report.busiestMonths.examples.map(\.id) == [1, 3, 5])
        #expect(report.busiestMonths.examples.map(\.filmCount) == [1, 1, 1])
        #expect(report.genres.mostFrequent.count == 5)
        #expect(report.genres.mostFrequent.examples.map(\.id) == [12, 18, 28])
        #expect(report.mostContributions.count == 5)
        #expect(report.mostContributions.examples.map(\.id) == [Club.a.id, Club.b.id, Club.c.id])
        #expect(report.mostContributions.examples.map(\.filmCount) == [2, 2, 2])
        #expect(source.leadingMemberName(for: report) == nil)
        let firstIDs = [Club.id(30), Club.id(31), Club.id(32)]
        #expect(report.bestRated.count == 5)
        #expect(report.bestRated.examples.map(\.filmID) == firstIDs)
        #expect(report.mostDivisive.count == 5)
        #expect(report.mostDivisive.examples.map(\.filmID) == firstIDs)
    }

    @Test func twoMembersWithTheSameNameRemainDistinctTiedContributors() throws {
        let other = User(id: Club.id(6), name: Club.a.name)
        let film = Club.film(30, "Gleichstand", Club.now, [
            Club.row(80, other, 8), Club.row(81, Club.a, nil, comment: "Text")
        ])
        let source = try Club.source([film], members: [other, Club.a])
        let report = try #require(YearInReviewClubCalculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026))
        #expect(report.mostContributions.count == 2)
        #expect(report.mostContributions.examples.map(\.id) == [Club.a.id, other.id])
        #expect(source.leadingMemberName(for: report) == nil)
    }

    @Test func anInactiveNamesakeMakesTheSoleLeadersLabelAmbiguous() throws {
        let inactive = User(id: Club.id(6), name: " a\n")
        let source = try Club.source(members: Club.members + [inactive])
        let report = try #require(YearInReviewClubCalculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026))
        #expect(report.mostContributions.count == 1)
        #expect(report.mostContributions.examples.first?.id == Club.a.id)
        #expect(report.mostContributions.examples.first?.filmCount == 4)
        #expect(source.leadingMemberName(for: report) == nil)
    }

    @Test func theSoleLeaderUsesOnlyAnUnambiguousCurrentProfileName() throws {
        for name in ["Alex", " \n"] {
            let current = User(id: Club.a.id, name: name)
            let source = try Club.source(members: [current, Club.b, Club.c])
            let report = try #require(YearInReviewClubCalculator.calculate(
                index: source.index(calendar: Club.calendar), year: 2026))
            let expected: String? = name == "Alex" ? "Alex" : nil
            #expect(report.mostContributions.examples.first?.id == current.id)
            #expect(source.leadingMemberName(for: report) == expected)
        }
    }

    @Test func anotherGroupOrRevisionCannotSupplyTheName() throws {
        let source = try Club.source()
        let report = try #require(YearInReviewClubCalculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026))
        let other = try Club.source(groupID: "another")
        let changed = YearInReviewSource(
            scope: source.scope, memberGroupID: Club.group, libraryRevision: 8,
            watched: Club.watched, backlog: [], members: Club.members
        )
        let newer = try #require(changed)
        #expect(source.leadingMemberName(for: report) == "A")
        #expect(other.leadingMemberName(for: report) == nil)
        #expect(newer.leadingMemberName(for: report) == nil)
    }

    @Test func theSameDisplayedMeanCanHideTwoDifferentLeaders() throws {
        let six: [RatingCriterion: Int] = [
            .music: 2, .action: 1, .humor: 1, .emotion: 1, .suspense: 1, .ambition: 1
        ]
        var seven = six
        seven[.erotic] = 1
        // Both would display 6.9. The lower mean has the larger spread.
        let low = Club.film(30, "145/21", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.music: 3]), Club.row(81, Club.b, nil, criteria: seven)
        ])
        let high = Club.film(31, "125/18", Club.now, [
            Club.row(82, Club.a, nil, criteria: [.music: 3]), Club.row(83, Club.b, nil, criteria: six)
        ])
        let index = try Club.source([high, low]).index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        #expect(report.bestRated.examples.map(\.filmID) == [high.id])
        #expect(report.mostDivisive.examples.map(\.filmID) == [low.id])
    }

    @Test func nearTiesUseTheTrueMaximumInEitherTraversalOrder() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let ids = [Club.id(11), Club.id(12), Club.id(13)]
        let films = ids.compactMap { index.films[$0] }
        try #require(films.count == 3)
        // Adjacent distances are under the tolerance, the endpoints are farther apart.
        let values = [8.0, 8.0 + 0.75e-9, 8.0 + 1.5e-9]
        for order in [[0, 1, 2], [2, 1, 0]] {
            var peak = YearInReviewFilmPeak()
            for position in order {
                peak.record(YearInReviewFilmEvidence(films[position]), value: values[position])
            }
            let result = peak.leaders(ifEmpty: .insufficientRatingVotes)
            #expect(result.count == 2)
            #expect(result.examples.map(\.filmID) == [Club.id(12), Club.id(13)])
        }
    }
}
