import Foundation

nonisolated enum YearInReviewPersonalCalculator {
    static func calculate(
        index: YearInReviewIndex, year: Int, memberID: UUID, period: YearInReviewPeriod = .selected
    ) -> YearInReviewPersonalReport? {
        calculate(index: index, year: year, memberID: memberID, period: period, checkpoint: {})
    }

    static func calculate(
        index: YearInReviewIndex, year: Int, memberID: UUID, period: YearInReviewPeriod = .selected,
        checkpoint: () throws -> Void
    ) rethrows -> YearInReviewPersonalReport? {
        try checkpoint()
        guard index.memberIDs.contains(memberID), let selection = index.selection(for: year) else { return nil }
        let slice = period == .selected ? selection.selected : selection.previous
        let range = period == .selected ? selection.periods.selected : selection.periods.previous
        let ownIDs = slice.byMember[memberID, default: []]
        var months: [YearInReviewFrequency<Int>] = []
        var scores = YearInReviewPersonalScores()
        var genres = YearInReviewGenreCounter()
        var directors = YearInReviewPeopleCounter()
        var cast = YearInReviewPeopleCounter()

        // Ownership was resolved once with the complete roster. Intersect the
        // two existing indices and visit only the selected contributions.
        for month in 1..<13 {
            try checkpoint()
            let ids = ownIDs.intersection(slice.byMonth[month, default: []])
            months.append(YearInReviewFrequency(id: month, filmCount: ids.count))
            for id in ids.sorted(by: { $0.uuidString < $1.uuidString }) {
                try checkpoint()
                guard let film = index.films[id], let watched = film.watchedDate, range.contains(watched),
                      let own = film.contributions[memberID] else { return nil }
                genres.record(film)
                try directors.record(film.directors, watched: watched, filmID: id, checkpoint: checkpoint)
                try cast.record(film.cast, watched: watched, filmID: id, checkpoint: checkpoint)
                try scores.record(film, own: own, memberID: memberID, checkpoint: checkpoint)
            }
        }

        let total = months.reduce(0) { $0 + $1.filmCount }
        guard total == ownIDs.count else { return nil }
        let peers = try scores.similarities(checkpoint: checkpoint)
        let directing = try directors.summary(checkpoint: checkpoint)
        let acting = try cast.summary(checkpoint: checkpoint)
        try checkpoint()
        return YearInReviewPersonalReport(
            scope: index.scope, libraryRevision: index.libraryRevision, memberID: memberID,
            year: period == .selected ? year : year - 1, period: period, range: range,
            filmCount: ownIDs.count, numericCount: scores.numericCount, scoreSum: scores.scoreSum,
            busiestMonths: YearInReviewFrequency<Int>.leaders(in: months, ifEmpty: .noContributions),
            bestRated: scores.best.leaders(), comparableFilmCount: scores.comparableFilmCount,
            largestGap: scores.gaps.leaders(), eligiblePeerCount: peers.eligibleCount, mostSimilar: peers.leaders,
            genres: genres.summary(), directors: directing, cast: acting
        )
    }
}
