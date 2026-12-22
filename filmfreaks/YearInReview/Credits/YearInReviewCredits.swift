import Foundation

nonisolated enum YearInReviewCreditRole: String, Hashable, Sendable {
    case cast, directors
}

/// One person in one role. Only the worker and the opening own the full
/// film list. The visible scene takes a bounded page in calendar order.
nonisolated struct YearInReviewCredit: Equatable, Sendable {
    let person: YearInReviewPerson
    let films: [YearInReviewPosterFilm]
}

nonisolated struct YearInReviewCredits: Equatable, Sendable {
    private let cast: [YearInReviewCredit]
    private let directors: [YearInReviewCredit]
    private let castCount: Int
    private let directorCount: Int

    func people(in role: YearInReviewCreditRole) -> [YearInReviewCredit] {
        role == .cast ? cast : directors
    }

    func total(in role: YearInReviewCreditRole) -> Int {
        role == .cast ? castCount : directorCount
    }

    static func make(
        index: YearInReviewIndex, report: YearInReviewPersonalReport,
        calendar: YearInReviewFilmCalendar, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        try checkpoint()
        guard report.period == .selected, report.scope == index.scope,
              report.libraryRevision == index.libraryRevision, index.memberIDs.contains(report.memberID),
              let year = index.selection(for: report.year), year.periods.selected == report.range,
              var actors = YearInReviewCreditEvidence(report.cast, filmCount: report.filmCount),
              var directors = YearInReviewCreditEvidence(report.directors, filmCount: report.filmCount)
        else { return nil }
        let own = year.selected.byMember[report.memberID, default: []]
        guard own.count == report.filmCount else { return nil }

        // The personal calendar already orders the member's films by local
        // viewing day and UUID. It includes text contributions and is not
        // restricted to the small set of grade examples in report.filmIDs.
        var visited = 0
        for month in calendar.months {
            guard let monthIDs = year.selected.byMonth[month] else { return nil }
            for poster in calendar.films(in: month) {
                try checkpoint()
                let id = poster.id
                guard own.contains(id), year.selected.filmIDs.contains(id), monthIDs.contains(id),
                      let film = index.films[id], film.id == id, film.contributions[report.memberID] != nil,
                      let watched = film.watchedDate, report.range.contains(watched), poster.month == month,
                      index.calendar.day(of: watched, year: report.year, month: month) == poster.day
                else { return nil }
                let title = film.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard poster.title == (title.isEmpty ? "Film ohne Titel" : title) else { return nil }
                visited += 1
                actors.record(film.cast, on: poster, watched: watched)
                directors.record(film.directors, on: poster, watched: watched)
            }
        }
        try checkpoint()
        guard visited == own.count, let cast = actors.verified(), let crew = directors.verified() else { return nil }
        return Self(cast: cast, directors: crew, castCount: report.cast.mostFrequent.count,
                    directorCount: report.directors.mostFrequent.count)
    }
}
