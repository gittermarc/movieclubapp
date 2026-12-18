import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewClubScoreTests {
    private typealias Club = YearInReviewHistory
    private typealias Calculator = YearInReviewClubCalculator

    @Test func filmVotesAndIndividualNumbersHaveSeparateDenominators() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        let bridge = try #require(index.films[Club.id(11)])
        let facts = YearInReviewFilmEvidence(bridge)
        #expect(facts.contributionCount == 3)
        #expect(facts.individualCount == 2)
        #expect(facts.individualAverage == 9)
        #expect(facts.deviation == 1)
        #expect(facts.rating == YearInReviewFilmRating(value: 8, voteCount: 1, source: .fazit))
        #expect(facts.rating?.isEligible == false)
        let mist = try #require(index.films[Club.id(14)])
        let text = YearInReviewFilmEvidence(mist)
        #expect(text.contributionCount == 1)
        #expect(text.individualCount == 0)
        #expect(text.individualAverage == nil)
        #expect(text.rating == nil)
        #expect(report.eligibleFilmCount == 2)
        #expect(report.comparableFilmCount == 3)
        #expect(report.bestRated.count == 1)
        #expect(report.bestRated.reason == nil)
        let best = try #require(report.bestRated.examples.first)
        #expect(best.filmID == Club.id(13))
        #expect(best.rating == YearInReviewFilmRating(value: 9, voteCount: 3, source: .fazit))
        #expect(best.deviation == 0)
        #expect(report.mostDivisive.count == 1)
        let harbor = try #require(report.mostDivisive.examples.first)
        #expect(harbor.filmID == Club.id(12))
        #expect(harbor.individualCount == 3)
        let sigma = try #require(harbor.deviation)
        #expect(abs(sigma - (8.0 / 3.0).squareRoot()) < 1e-12)
    }

    @Test func threeCriteriaScoresCannotTurnOneFazitIntoFourVotes() throws {
        let d = User(id: Club.id(6), name: "D")
        let film = Club.film(30, "Ein Fazit", Club.now, [
            Club.row(80, Club.a, 10), Club.row(81, Club.b, nil, criteria: [.music: 3]),
            Club.row(82, Club.c, nil, criteria: [.action: 1, .music: 2]),
            Club.row(83, d, nil, criteria: [.music: 2, .action: 1])
        ])
        let index = try Club.source([film], members: Club.members + [d]).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        #expect(report.totals.average == 7.5)
        #expect(report.eligibleFilmCount == 0)
        #expect(report.bestRated.count == 0)
        #expect(report.bestRated.examples.isEmpty)
        #expect(report.bestRated.reason == .insufficientRatingVotes)
        let evidence = try #require(report.mostDivisive.examples.first)
        #expect(evidence.individualCount == 4)
        #expect(evidence.rating == YearInReviewFilmRating(value: 10, voteCount: 1, source: .fazit))
        let sigma = try #require(evidence.deviation)
        #expect(abs(sigma - 2.5) < 1e-12)
    }

    @Test func criteriaOnlyCountEachPersonOnceEvenWithDifferentNumbersOfCriteria() throws {
        let film = Club.film(30, "Kriterien", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.action: 3]),
            Club.row(81, Club.b, nil, criteria: [.action: 1, .music: 2]),
            Club.row(82, Club.c, nil, comment: "Text")
        ])
        let index = try Club.source([film]).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        let evidence = try #require(report.bestRated.examples.first)
        #expect(evidence.rating == YearInReviewFilmRating(value: 7.5, voteCount: 2, source: .criteria))
        #expect(evidence.deviation == 2.5)
        #expect(report.totals.average == 7.5)
        #expect(report.totals.activeMemberCount == 3)
    }

    @Test func aSingleNumberHasNoSpreadAndNoClubWin() throws {
        let film = Club.film(30, "Einzelstimme", Club.now, [
            Club.row(80, Club.a, 9), Club.row(81, Club.b, nil, comment: "Text")
        ])
        let index = try Club.source([film]).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        #expect(report.totals.numericCount == 1)
        #expect(report.totals.average == 9)
        #expect(report.comparableFilmCount == 0)
        #expect(report.mostDivisive.reason == .insufficientIndividualScores)
        #expect(report.bestRated.reason == .insufficientRatingVotes)
    }

    @Test func pureTextIsActivityEvenWhenNoFilmHasNumbers() throws {
        let film = Club.film(30, "Text", Club.now, [Club.row(80, Club.b, nil, comment: "Text")])
        let source = try Club.source([film])
        let report = try #require(Calculator.calculate(index: source.index(calendar: Club.calendar), year: 2026))
        #expect(report.totals == YearInReviewTotals(
            filmCount: 1, filmsWithContributions: 1, contributionCount: 1,
            numericCount: 0, activeMemberCount: 1, scoreSum: 0))
        #expect(report.totals.average == nil)
        #expect(report.bestRated.reason == .noNumbers)
        #expect(report.mostDivisive.reason == .noNumbers)
        #expect(report.mostContributions.reason == nil)
        #expect(source.leadingMemberName(for: report) == "B")
    }

    @Test func noRosterStillAllowsFilmsMonthsAndGenres() throws {
        let index = try Club.source(members: []).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        #expect(report.memberCount == 0)
        #expect(report.totals.filmCount == 5)
        #expect(report.totals.filmsWithContributions == 0)
        #expect(report.totals.contributionCount == 0)
        #expect(report.totals.average == nil)
        #expect(report.busiestMonths.examples.first?.id == 3)
        #expect(report.genres.coveredFilmCount == 4)
        #expect(report.mostContributions.reason == .noMembers)
        #expect(report.bestRated.reason == .noMembers)
        #expect(report.mostDivisive.reason == .noMembers)
    }

    @Test func equalFractionalScoresNeverClaimDisagreement() throws {
        let film = Club.film(30, "Einig", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.music: 1]),
            Club.row(81, Club.b, nil, criteria: [.music: 1, .action: 1]),
            Club.row(82, Club.c, nil, criteria: [.action: 1])
        ])
        let index = try Club.source([film]).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        #expect(report.comparableFilmCount == 1)
        #expect(report.bestRated.examples.first?.deviation == 0)
        #expect(report.mostDivisive.count == 0)
        #expect(report.mostDivisive.reason == .noDisagreement)
    }
}
