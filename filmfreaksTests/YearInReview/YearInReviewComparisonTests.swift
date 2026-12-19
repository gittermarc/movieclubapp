import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewComparisonTests {
    private typealias Club = YearInReviewHistory
    private typealias Compare = YearInReviewComparisonCalculator

    @Test func clubUsesEightNumbersFromThreeFilmsAndSixFromThePriorThree() async throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let result = await Task.detached {
            YearInReviewComparisonCalculator.calculate(index: index, club: report)
        }.value
        let comparison = try #require(result)
        #expect(comparison.ruleVersion == 1)
        #expect(comparison.scope == index.scope)
        #expect(comparison.libraryRevision == 7)
        #expect(comparison.memberID == nil)
        #expect(comparison.selected.filmCount == 5)
        #expect(comparison.previous.filmCount == 3)
        #expect(comparison.filmDifference == 2)
        #expect(comparison.selected.numericFilmCount == 3)
        #expect(comparison.selected.numericCount == 8)
        #expect(comparison.selected.scoreSum == 69)
        #expect(comparison.selected.average == 8.625)
        #expect(comparison.previous.numericFilmCount == 3)
        #expect(comparison.previous.numericCount == 6)
        #expect(comparison.previous.scoreSum == 42)
        #expect(comparison.previous.average == 7)
        #expect(comparison.averageDifference == 1.625)
        #expect(comparison.selected.coveredFilmCount == 4)
        #expect(comparison.previous.coveredFilmCount == 0)
        #expect(!comparison.canCompareGenres)
        #expect(comparison.genreShifts.isEmpty)
    }

    @Test func personalCountsIncludeTextWhileMeansKeepFullPrecision() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let personal = try #require(YearInReviewPersonalCalculator.calculate(
            index: index, year: 2026, memberID: Club.a.id))
        let mine = try #require(Compare.calculate(index: index, personal: personal))
        #expect(mine.memberID == Club.a.id)
        #expect(mine.selected.filmCount == 4)
        #expect(mine.previous.filmCount == 3)
        #expect(mine.filmDifference == 1)
        #expect(mine.selected.numericFilmCount == 3)
        #expect(mine.selected.numericCount == 3)
        #expect(mine.selected.average == 23.0 / 3.0)
        #expect(mine.previous.numericFilmCount == 3)
        #expect(mine.previous.numericCount == 3)
        #expect(mine.previous.average == 21.0 / 3.0)
        let difference = try #require(mine.averageDifference)
        #expect(abs(difference - 2.0 / 3.0) < 1e-12)

        let other = try #require(YearInReviewPersonalCalculator.calculate(
            index: index, year: 2026, memberID: Club.c.id))
        let c = try #require(Compare.calculate(index: index, personal: other))
        #expect(c.selected.filmCount == 3)
        #expect(c.selected.numericCount == 2)
        #expect(c.selected.average == 9.5)
        #expect(c.previous.filmCount == 0)
        #expect(c.previous.average == nil)
        #expect(c.filmDifference == nil)
        #expect(c.averageDifference == nil)
    }

    @Test func fourNumbersOnTwoFilmsDoNotSupportAMeanChangeOnEitherSide() throws {
        let date = Club.instant("2025-03-01T12:00:00Z")
        let films = [
            Club.film(30, "Viele Stimmen", date, [
                Club.row(70, Club.a, 8), Club.row(71, Club.b, 9), Club.row(72, Club.c, 10)
            ]),
            Club.film(31, "Kriterien", date, [Club.row(73, Club.a, nil, criteria: [.music: 3])]),
            Club.film(32, "Nur Text", date, [
                Club.row(74, Club.a, 7), Club.row(75, Club.a, nil, comment: "Text", updated: Club.now)
            ])
        ]
        let surrounding = [2024, 2026].flatMap { year -> [Movie] in
            let day = Club.instant("\(year)-01-01T12:00:00Z")
            return (0..<3).map { offset in
                let key = UInt8((year == 2024 ? 40 : 50) + offset)
                return Club.film(key, "Film", day, [Club.row(key + 60, Club.a, 6)])
            }
        }
        let index = try Club.source(films + surrounding).index(calendar: Club.calendar)
        for year in [2025, 2026] {
            let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: year))
            let comparison = try #require(Compare.calculate(index: index, club: club))
            let small = year == 2025 ? comparison.selected : comparison.previous
            let large = year == 2025 ? comparison.previous : comparison.selected
            #expect(small.filmCount == 3)
            #expect(small.numericFilmCount == 2)
            #expect(small.numericCount == 4)
            #expect(small.average == 37.0 / 4.0)
            #expect(large.numericFilmCount == 3)
            #expect(large.average == 6)
            #expect(comparison.filmDifference == 0)
            #expect(comparison.averageDifference == nil)
        }
    }

    @Test func anUnchangedClubMeanCanIncludeALowerPersonalMean() throws {
        let current = [
            Club.film(30, "Eins", Club.now, [Club.row(80, Club.a, 8), Club.row(81, Club.b, 6)]),
            Club.film(31, "Zwei", Club.now, [Club.row(82, Club.a, 6), Club.row(83, Club.b, 8)]),
            Club.film(32, "Drei", Club.now, [Club.row(84, Club.a, 5), Club.row(85, Club.b, 9)])
        ]
        let pastIDs = [Club.id(21), Club.id(22), Club.id(23), Club.id(24)]
        let past = Club.watched.filter { pastIDs.contains($0.id) }
        let index = try Club.source(current + past).index(calendar: Club.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let all = try #require(Compare.calculate(index: index, club: club))
        #expect(all.selected.scoreSum == 42)
        #expect(all.previous.scoreSum == 42)
        #expect(all.averageDifference == 0)
        let personal = try #require(YearInReviewPersonalCalculator.calculate(
            index: index, year: 2026, memberID: Club.a.id))
        let mine = try #require(Compare.calculate(index: index, personal: personal))
        #expect(mine.selected.average == 19.0 / 3.0)
        #expect(mine.previous.average == 7)
        let change = try #require(mine.averageDifference)
        #expect(abs(change + 2.0 / 3.0) < 1e-12)
    }

    @Test func aDifferentScopeDayOrPeriodCannotBecomeTheSelectedSample() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let personal = try #require(YearInReviewPersonalCalculator.calculate(
            index: index, year: 2026, memberID: Club.a.id))
        let foreign = try Club.source(groupID: "different").index(calendar: Club.calendar)
        let tomorrow = YearInReviewCalendar(now: Club.instant("2026-10-01T00:00:00Z"),
                                            timeZone: TimeZone(secondsFromGMT: 0)!, locale: Locale(identifier: "de_DE"))
        let later = try Club.source().index(calendar: tomorrow)
        for wrong in [foreign, later] {
            #expect(Compare.calculate(index: wrong, club: club) == nil)
            #expect(Compare.calculate(index: wrong, personal: personal) == nil)
        }
        let previous = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026, period: .previous))
        #expect(Compare.calculate(index: index, club: previous) == nil)
    }

    @Test func cancelledPriorSliceCannotPublishPartialResults() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        var checkpoints = 0
        do {
            _ = try Compare.calculate(index: index, club: club) {
                checkpoints += 1
                if checkpoints == 4 { throw CancellationError() }
            }
            Issue.record("Cancellation must interrupt the comparison.")
        } catch is CancellationError {
            #expect(checkpoints == 4)
        }
    }
}
