import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewOpeningSelectionTests {
    private typealias Club = YearInReviewHistory

    @Test(arguments: [0, 1, 2, 3, 4, 5])
    func smallOpeningsUseEachAvailableFilmExactlyOnce(amount: Int) throws {
        let films = Array(Club.watched.prefix(amount))
        let index = try Club.source(films).index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let projection = YearInReviewFilmCalendar.make(index: index, club: report, checkpoint: {})
        let calendar = try #require(projection)
        #expect(calendar.opening.count == amount)
        #expect(calendar.opening.map(\.id) == films.map(\.id))
        let monthFilms = calendar.months.flatMap { calendar.films(in: $0) }
        #expect(monthFilms == calendar.opening)
        if amount == 0 { #expect(calendar.months.isEmpty && calendar.leaders.isEmpty) }
    }

    @Test func exhaustedMonthsGiveTheirRemainingPlacesToOtherMonths() {
        let january = month(1, count: 1)
        let march = month(3, count: 9)
        let august = month(8, count: 1)
        let posters = YearInReviewOpeningSelection.posters(months: [1, 3, 8],
                                                           byMonth: [1: january, 3: march, 8: august])
        #expect(posters == [january[0], march[0], march[4], march[8], august[0]])
    }

    @Test func aPartialRefillSamplesBothEndsOrTheEarlierMiddle() {
        let a = month(1, count: 4)
        let b = month(3, count: 4)
        let c = month(6, count: 4)
        let d = month(9, count: 4)
        let months = [1: a, 3: b, 6: c, 9: d]
        let two = YearInReviewOpeningSelection.posters(months: [1, 3, 6], byMonth: months)
        #expect(two == [a[0], a[3], b[1], c[0], c[3]])
        let one = YearInReviewOpeningSelection.posters(months: [1, 3, 6, 9], byMonth: months)
        #expect(one == [a[1], b[0], b[3], c[1], d[1]])
    }

    private func month(_ number: Int, count: Int) -> [YearInReviewPosterFilm] {
        (0..<count).map { index in
            let id = Club.id(UInt8(number * 20 + index))
            return YearInReviewPosterFilm(id: id, title: "Motiv", day: index + 1, month: number)
        }
    }
}
