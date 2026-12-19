import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewGenreShiftTests {
    private typealias Club = YearInReviewHistory
    private typealias Shift = YearInReviewGenreShift

    private func comparison(_ films: [Movie], member: User? = nil) throws -> YearInReviewComparison {
        let index = try Club.source(films).index(calendar: Club.calendar)
        if let member {
            let report = try #require(YearInReviewPersonalCalculator.calculate(
                index: index, year: 2026, memberID: member.id))
            return try #require(YearInReviewComparisonCalculator.calculate(index: index, personal: report))
        }
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        return try #require(YearInReviewComparisonCalculator.calculate(index: index, club: report))
    }

    private func movies(_ year: Int, _ genreRows: [[Int]]) -> [Movie] {
        let date = Club.instant("\(year)-06-01T12:00:00Z")
        return genreRows.enumerated().map { position, genres in
            let key = UInt8((year == 2025 ? 30 : 40) + position)
            let member = position < 3 ? Club.a : Club.b
            let text = Club.row(key + 50, member, nil, comment: "Text")
            var movie = Club.film(key, "Film", date, [text])
            movie.genreIds = genres
            return movie
        }
    }

    @Test func thrillerMovesFromOneQuarterToThreeQuartersWithDifferentPersonalCoverage() throws {
        var current = movies(2026, [[18, 53, 53], [18, 53], [53, 18], [18], [99999]])
        current[4].genres = ["Thriller"]
        var prior = movies(2025, [[-7, 0], [18], [18], [18], []])
        prior[0].genres = ["Thriller", "Drama", "Drama"]
        let films = current + prior
        let club = try comparison(films)
        #expect(club.selected.filmCount == 5)
        #expect(club.previous.filmCount == 5)
        #expect(club.selected.coveredFilmCount == 4)
        #expect(club.previous.coveredFilmCount == 4)
        #expect(club.averageDifference == nil)
        #expect(club.canCompareGenres)
        #expect(club.genreShiftCount == 1)
        #expect(club.genreShifts == [Shift(id: 53, selectedCount: 3, previousCount: 1, percentagePoints: 50)])

        let a = try comparison(films, member: Club.a)
        #expect(a.selected.filmCount == 3)
        #expect(a.selected.coveredFilmCount == 3)
        #expect(a.previous.coveredFilmCount == 3)
        let shift = try #require(a.genreShifts.first)
        #expect(shift.id == 53)
        #expect(shift.selectedCount == 3)
        #expect(shift.previousCount == 1)
        #expect(abs(shift.percentagePoints - 200.0 / 3.0) < 1e-12)

        let b = try comparison(films, member: Club.b)
        #expect(b.selected.coveredFilmCount == 1)
        #expect(b.previous.coveredFilmCount == 1)
        #expect(!b.canCompareGenres)
        #expect(b.genreShifts.isEmpty)
    }

    @Test func opposingNewAndDisappearingGenresShareTheLeadAcrossUnequalSamples() throws {
        let current = movies(2026, [[18, 53, 80], [18], [18]])
        let previous = movies(2025, [[18, 28, 35], [18, 28, 35], [18], [18], [18], [18]])
        let films = current + previous
        let result = try comparison(films)
        let shuffled = try comparison(Array(films.reversed()))
        #expect(result == shuffled)
        #expect(result.selected.coveredFilmCount == 3)
        #expect(result.previous.coveredFilmCount == 6)
        #expect(result.genreShiftCount == 4)
        #expect(result.genreShifts.map(\.id) == [28, 35, 53])
        #expect(result.genreShifts.map(\.selectedCount) == [0, 0, 1])
        #expect(result.genreShifts.map(\.previousCount) == [2, 2, 0])
        let third = 100.0 / 3.0
        #expect(result.genreShifts.map(\.percentagePoints) == [-third, -third, third])
    }

    @Test func identicalSharesWithDifferentCountsHaveNoLargestChange() throws {
        let current = movies(2026, [[53], [18], [18]])
        let previous = movies(2025, [[53], [53], [18], [18], [18], [18]])
        let result = try comparison(current + previous)
        #expect(result.canCompareGenres)
        #expect(result.genreShiftCount == 0)
        #expect(result.genreShifts.isEmpty)
        #expect(result.filmDifference == -3)
    }

    @Test func twoKnownFilmsOnEitherSideCannotEstablishAGenreShift() throws {
        let enough = [[18], [18], [18]]
        let sparse = [[53], [53], [99999], []]
        for sparseCurrent in [true, false] {
            let current = movies(2026, sparseCurrent ? sparse : enough)
            let previous = movies(2025, sparseCurrent ? enough : sparse)
            let result = try comparison(current + previous)
            #expect(result.selected.coveredFilmCount == (sparseCurrent ? 2 : 3))
            #expect(result.previous.coveredFilmCount == (sparseCurrent ? 3 : 2))
            #expect(!result.canCompareGenres)
            #expect(result.genreShiftCount == 0)
            #expect(result.genreShifts.isEmpty)
        }
    }
}
