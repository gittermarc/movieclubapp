import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewIndexTests {
    private typealias Club = YearInReviewHistory

    @Test func fiveFilmsTenContributionsEightNumbers() throws {
        let source = try Club.source()
        let index = source.index(calendar: Club.calendar)
        let selected = try #require(index.selection(for: 2026)).selected
        let films = selected.filmIDs.compactMap { index.films[$0] }
        let rows = films.flatMap { $0.contributions.values }
        let numbers = rows.compactMap(\.value)
        #expect(films.count == 5)
        #expect(Set(films.map(\.title)) == ["Brücke", "Hafen", "Flut", "Nebel", "Licht"])
        #expect(rows.count == 10)
        #expect(numbers.count == 8)
        #expect(numbers.sorted() == [6, 8, 8, 9, 9, 9, 10, 10])
        #expect(selected.byMonth == [1: [Club.id(11)], 3: [Club.id(12), Club.id(13), Club.id(14)],
                                     8: [Club.id(15)]])
        #expect(selected.byMember[Club.a.id] == [Club.id(11), Club.id(12), Club.id(13), Club.id(14)])
        #expect(selected.byMember[Club.b.id] == [Club.id(11), Club.id(12), Club.id(13)])
        #expect(selected.byMember[Club.c.id] == [Club.id(11), Club.id(12), Club.id(13)])
        #expect(index.memberIDs == [Club.a.id, Club.b.id, Club.c.id])
        #expect(source.memberDisplayNames == [Club.a.id: "A", Club.b.id: "B", Club.c.id: "C"])
        #expect(index.undatedFilmIDs == [Club.id(16)])
        let undated = try #require(index.films[Club.id(16)])
        #expect(undated.watchedDate == nil)
        #expect(undated.contributions[Club.b.id]?.value == 4)
        #expect(index.futureFilmIDs.isEmpty)
    }

    @Test func individualScoresKeepTheirOriginAndTextIsNotZero() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let bridge = try #require(index.films[Club.id(11)])
        #expect(bridge.contributions[Club.a.id]?.source == .fazit)
        #expect(bridge.contributions[Club.a.id]?.value == 8)
        #expect(bridge.contributions[Club.b.id]?.source == .criteria)
        #expect(bridge.contributions[Club.b.id]?.value == 10)
        #expect(bridge.contributions[Club.c.id]?.source == .unscored)
        #expect(bridge.contributions[Club.c.id]?.value == nil)
        let mist = try #require(index.films[Club.id(14)])
        #expect(mist.contributions.count == 1)
        #expect(mist.contributions[Club.a.id]?.source == .unscored)
        #expect(mist.contributions[Club.a.id]?.value == nil)
        let light = try #require(index.films[Club.id(15)])
        #expect(light.contributions.isEmpty)
        #expect(light.genreIDs.isEmpty)
        #expect(bridge.genreIDs == [53])
        #expect(index.films[Club.id(12)]?.genreIDs == [53])
        #expect(mist.genreIDs == [53])
        #expect(index.films[Club.id(13)]?.genreIDs == [18])
    }

    @Test func previousToDateAndTheWholePreviousYearStayIndependent() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        #expect(index.availableYears == [2026, 2025])
        let current = try #require(index.selection(for: 2026))
        let past = try #require(index.selection(for: 2025))
        let firstThree: Set<UUID> = [Club.id(21), Club.id(22), Club.id(23)]
        #expect(current.previous.filmIDs == firstThree)
        #expect(current.previous.byMember == [Club.a.id: firstThree, Club.b.id: firstThree])
        #expect(current.previous.byMonth[9] == [Club.id(23)])
        #expect(current.previous.byMonth[12] == nil)
        #expect(past.selected.filmIDs == firstThree.union([Club.id(24)]))
        #expect(past.selected.byMonth[12] == [Club.id(24)])
        #expect(index.films[Club.id(24)]?.contributions[Club.a.id]?.value == 5)
        #expect(past.previous.filmIDs.isEmpty)
        let ids = [Club.id(21), Club.id(22), Club.id(23)]
        let a = ids.compactMap { index.films[$0]?.contributions[Club.a.id]?.value }
        let b = ids.compactMap { index.films[$0]?.contributions[Club.b.id]?.value }
        #expect(a == [6, 7, 8])
        #expect(b == [8, 7, 6])
    }

    @Test func onlyOccupiedPastYearsAndTheCurrentYearAreSelectable() throws {
        let past = Club.film(30, "Älter", Club.instant("2023-12-31T23:59:59Z"))
        let old = Club.film(31, "Alt", Club.instant("2024-12-31T23:59:59Z"))
        let future = Club.film(32, "Morgen", Club.instant("2026-10-01T00:00:00Z"))
        let later = Club.film(33, "Später", Club.instant("2027-01-01T00:00:00Z"))
        let index = try Club.source([past, old, future, later]).index(calendar: Club.calendar)
        #expect(index.availableYears == [2026, 2024, 2023])
        #expect(index.futureFilmIDs == [future.id, later.id])
        #expect(index.undatedFilmIDs.isEmpty)
        #expect(Set(index.films.keys) == [past.id, old.id])
        #expect(index.selection(for: 2027) == nil)
        #expect(index.selection(for: 2025) == nil)
        let current = try #require(index.selection(for: 2026))
        #expect(current.selected.filmIDs.isEmpty)
        #expect(current.previous.filmIDs.isEmpty)
        let closed = try #require(index.selection(for: 2024))
        #expect(closed.previous.filmIDs == [past.id])
        #expect(closed.selected.filmIDs == [old.id])
    }

    @Test func oneBoundSourceCanBeReindexedAtTheLocalDateBoundary() throws {
        let movie = Club.film(30, "Mitternacht", Club.instant("2025-12-31T23:00:00Z"))
        let source = try Club.source([movie])
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let berlin = YearInReviewCalendar(now: Club.now, timeZone: zone)
        let utc = source.index(calendar: Club.calendar)
        let local = source.index(calendar: berlin)
        #expect(utc.years[2025]?.byMonth[12] == [movie.id])
        #expect(local.years[2026]?.byMonth[1] == [movie.id])
        #expect(local.availableYears == [2026])
    }
}
