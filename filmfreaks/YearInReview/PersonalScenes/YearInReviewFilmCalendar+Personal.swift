import Foundation

extension YearInReviewFilmCalendar {
    /// Validate the admitted personal calendar on the worker. Retain at most
    /// three gap motifs and three award motifs, including any overlap.
    nonisolated func personalPosters(
        index: YearInReviewIndex, slice: YearInReviewSlice, snapshot: YearInReviewPersonalSnapshot,
        checkpoint: () throws -> Void
    ) rethrows -> [UUID: YearInReviewPosterFilm]? {
        let report = snapshot.report
        let own = slice.byMember[report.memberID, default: []]
        guard own.count == report.filmCount, report.numericCount <= own.count else { return nil }
        let needed = report.filmIDs
        var posters: [UUID: YearInReviewPosterFilm] = [:]
        var count = 0
        for month in months {
            guard let monthIDs = slice.byMonth[month] else { return nil }
            for poster in films(in: month) {
                try checkpoint()
                guard own.contains(poster.id), monthIDs.contains(poster.id), poster.month == month else { return nil }
                count += 1
                guard needed.contains(poster.id) else { continue }
                guard let film = index.films[poster.id], film.id == poster.id,
                      snapshot.filmTitles[poster.id] == film.title,
                      poster.title == YearInReviewPersonalText.title(poster.id, in: snapshot.filmTitles),
                      index.calendar.day(of: film.watchedDate, year: report.year, month: month) == poster.day
                else { return nil }
                posters[poster.id] = poster
            }
        }
        guard count == own.count, posters.count == needed.count else { return nil }
        return posters
    }
}
