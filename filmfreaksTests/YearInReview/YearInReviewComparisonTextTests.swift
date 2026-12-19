import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewComparisonTextTests {
    private typealias History = YearInReviewHistory
    private typealias Compare = YearInReviewComparisonCalculator
    private typealias Labels = YearInReviewComparisonText

    @Test func historicalLabelsRetainTheDifferentFilmAndVoteBases() throws {
        let source = try History.source()
        let index = source.index(calendar: History.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let report = try #require(Compare.calculate(index: index, club: club))
        let snapshot = YearInReviewSnapshot(
            report: club, years: index.availableYears, currentYear: 2026, currentMonth: 9, currentDay: 30,
            fallbackFromYear: nil, leadingMemberName: "A", filmTitles: [:], comparison: report
        )
        #expect(Labels.yearMenu(snapshot, perspective: .club) == "Jahr wählen. Unser Jahr, 1. Januar bis 30. September")
        #expect(Labels.yearMenu(snapshot, perspective: .personal) == "Jahr wählen. Mein Jahr, 1. Januar bis 30. September")
        #expect(Labels.period(report.selected) == "1. Januar bis 30. September 2026")
        #expect(Labels.period(report.previous) == "1. Januar bis 30. September 2025")
        #expect(Labels.basis(report.selected) == "8 Noten zu 3 Filmen")
        #expect(Labels.basis(report.previous) == "6 Noten zu 3 Filmen")
        #expect(Labels.filmChange(report) == "2 Filme mehr")
        #expect(Labels.averageChange(report) == "Der Schnitt liegt um 1,625 Punkte höher.")
        let own = YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: History.a.id)
        let mine = try #require(own)
        let personal = try #require(Compare.calculate(index: index, personal: mine))
        #expect(Labels.basis(personal.selected) == "3 Noten zu 3 Filmen")
        #expect(Labels.filmChange(personal) == "1 Film mehr mit deinem Beitrag")
        #expect(Labels.averageChange(personal) == "Du hast im Schnitt 0,667 Punkte höher bewertet.")
    }

    @Test func missingComparisonAndSingleFilmNeverDescribeAGradeChange() throws {
        let score = History.row(81, History.a, 9)
        let film = History.film(31, "Nur einer", History.instant("2025-12-31T12:00:00Z"), [score])
        let source = try History.source([film])
        let index = source.index(calendar: History.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2025))
        let changes = try #require(Compare.calculate(index: index, club: club))
        #expect(Labels.period(changes.selected) == "1. Januar bis 31. Dezember 2025")
        #expect(Labels.period(changes.previous) == "1. Januar bis 31. Dezember 2024")
        #expect(Labels.filmChange(changes) == "Für 2024 fehlt die Vergleichsbasis.")
        #expect(Labels.basis(changes.selected) == "Einzelstand · 1 Note zu 1 Film")
        #expect(Labels.averageChange(changes).contains("mindestens 3 Filme mit Note"))
        #expect(Labels.missingGenres(changes).contains("mindestens 3 Filme mit bekanntem Genre"))
    }

    @Test func inclusiveLeapDayAndPreviousCutoffAreVisibleSeparately() throws {
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let calendar = YearInReviewCalendar(now: History.instant("2024-02-29T12:00:00Z"),
                                            timeZone: zone, locale: Locale(identifier: "de_DE"))
        let source = try History.source([])
        let index = source.index(calendar: calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2024))
        let report = try #require(Compare.calculate(index: index, club: club))
        #expect(report.leapDayAdjusted)
        #expect(Labels.period(report.selected) == "1. Januar bis 29. Februar 2024")
        #expect(Labels.period(report.previous) == "1. Januar bis 28. Februar 2023")
    }

    @Test func genreShiftShowsBothFractionsAndEachTiedDirection() throws {
        var films: [Movie] = []
        for position in 0..<8 {
            let current = position < 4
            let date = current ? History.now : History.instant("2025-03-01T12:00:00Z")
            let genre = position % 4 < (current ? 3 : 1) ? "Thriller" : "Drama"
            films.append(History.film(30 + UInt8(position), "Film", date, genre: genre))
        }
        let source = try History.source(films)
        let index = source.index(calendar: History.calendar)
        let club = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let comparison = try #require(Compare.calculate(index: index, club: club))
        let first = try #require(comparison.genreShifts.first)
        let second = try #require(comparison.genreShifts.last)
        #expect(Labels.genreChange(first, name: "Drama") == "Drama · 50 Prozentpunkte weniger")
        #expect(Labels.genreChange(second, name: "Thriller") == "Thriller · 50 Prozentpunkte mehr")
        #expect(Labels.genreBasis(second, in: comparison) == "2026 · 3 von 4 Filmen / 2025 · 1 von 4 Filmen")
    }
}
