import Foundation

nonisolated enum YearInReviewComparisonCalculator {
    static func calculate(
        index: YearInReviewIndex, club: YearInReviewClubReport
    ) -> YearInReviewComparison? {
        calculate(index: index, club: club, checkpoint: {})
    }

    static func calculate(
        index: YearInReviewIndex, personal: YearInReviewPersonalReport
    ) -> YearInReviewComparison? {
        calculate(index: index, personal: personal, checkpoint: {})
    }

    static func calculate(
        index: YearInReviewIndex, club: YearInReviewClubReport, checkpoint: () throws -> Void
    ) rethrows -> YearInReviewComparison? {
        try checkpoint()
        guard club.period == .selected, club.scope == index.scope, club.libraryRevision == index.libraryRevision,
              let window = index.selection(for: club.year), window.periods.selected == club.range,
              window.selected.filmIDs.count == club.totals.filmCount else { return nil }
        let current = Values(numericFilmCount: club.numericFilmCount, numericCount: club.totals.numericCount,
                             scoreSum: club.totals.scoreSum, genres: club.genres)
        return try compare(index: index, window: window, year: club.year, memberID: nil,
                           selected: current, checkpoint: checkpoint)
    }

    static func calculate(
        index: YearInReviewIndex, personal: YearInReviewPersonalReport, checkpoint: () throws -> Void
    ) rethrows -> YearInReviewComparison? {
        try checkpoint()
        guard personal.period == .selected, personal.scope == index.scope,
              personal.libraryRevision == index.libraryRevision, index.memberIDs.contains(personal.memberID),
              let window = index.selection(for: personal.year), window.periods.selected == personal.range,
              window.selected.byMember[personal.memberID, default: []].count == personal.filmCount else { return nil }
        // PR01 resolves at most one number per member and film.
        let current = Values(numericFilmCount: personal.numericCount, numericCount: personal.numericCount,
                             scoreSum: personal.scoreSum, genres: personal.genres)
        return try compare(index: index, window: window, year: personal.year, memberID: personal.memberID,
                           selected: current, checkpoint: checkpoint)
    }

    private static func compare(
        index: YearInReviewIndex, window: YearInReviewSelection, year: Int, memberID: UUID?,
        selected: Values, checkpoint: () throws -> Void
    ) rethrows -> YearInReviewComparison? {
        let dates = window.periods
        guard let last = index.calendar.lastDay(in: dates.selected),
              let previousLast = index.calendar.lastDay(in: dates.previous),
              let previous = try previousValues(index: index, window: window, memberID: memberID,
                                                checkpoint: checkpoint) else { return nil }
        let shifts = YearInReviewGenreShift.leaders(selected: selected.genres, previous: previous.genres)
        try checkpoint()
        return YearInReviewComparison(
            scope: index.scope, libraryRevision: index.libraryRevision, memberID: memberID,
            isCurrentYear: year == index.calendar.currentYear,
            selected: selected.sample(year: year, range: dates.selected, end: last),
            previous: previous.sample(year: year - 1, range: dates.previous, end: previousLast),
            genreShiftCount: shifts.count, genreShifts: Array(shifts.prefix(YearInReviewClubRules.exampleLimit))
        )
    }

    /// The selected report already has the required facts. Visit only the earlier
    /// monthly sets in the PR02/04 summation order. No second cast or pair ranking.
    private static func previousValues(
        index: YearInReviewIndex, window: YearInReviewSelection, memberID: UUID?,
        checkpoint: () throws -> Void
    ) rethrows -> Values? {
        let prior = window.previous
        let own = memberID.map { prior.byMember[$0, default: []] }
        var genres = YearInReviewGenreCounter()
        var scoredFilms = 0
        var numbers = 0
        var sum = 0.0
        for month in 1..<13 {
            try checkpoint()
            let monthly = prior.byMonth[month, default: []]
            let ids = own?.intersection(monthly) ?? monthly
            for id in ids.sorted(by: { $0.uuidString < $1.uuidString }) {
                try checkpoint()
                guard let film = index.films[id], let date = film.watchedDate,
                      window.periods.previous.contains(date) else { return nil }
                genres.record(film)
                if let memberID {
                    guard let row = film.contributions[memberID] else { return nil }
                    guard let value = row.value else { continue }
                    numbers += 1
                    sum += value
                } else {
                    let facts = YearInReviewFilmEvidence(film)
                    guard facts.individualCount > 0 else { continue }
                    numbers += facts.individualCount
                    sum += facts.individualSum
                }
                scoredFilms += 1
            }
        }
        let coverage = genres.summary()
        guard coverage.filmCount == (own?.count ?? prior.filmIDs.count) else { return nil }
        return Values(numericFilmCount: scoredFilms, numericCount: numbers, scoreSum: sum, genres: coverage)
    }

    private nonisolated struct Values {
        let numericFilmCount: Int
        let numericCount: Int
        let scoreSum: Double
        let genres: YearInReviewGenres

        func sample(year: Int, range: Range<Date>, end: (month: Int, day: Int)) -> YearInReviewComparisonSample {
            YearInReviewComparisonSample(
                year: year, range: range, lastMonth: end.month, lastDay: end.day,
                filmCount: genres.filmCount, numericFilmCount: numericFilmCount,
                numericCount: numericCount, scoreSum: scoreSum, coveredFilmCount: genres.coveredFilmCount
            )
        }
    }
}
