import Foundation

/// Local evidence for one admitted film. No external ID or image key.
nonisolated struct YearInReviewPosterFilm: Identifiable, Equatable, Sendable {
    let id: UUID
    let title: String
    let day: Int
    let month: Int
}

/// One projection per report, produced on its existing detached worker.
/// The UI only reads the five opening slots and slices of a selected month.
nonisolated struct YearInReviewFilmCalendar: Sendable {
    let opening: [YearInReviewPosterFilm]
    let months: [Int]
    let leaders: [Int]
    private let byMonth: [Int: [YearInReviewPosterFilm]]

    func films(in month: Int) -> [YearInReviewPosterFilm] {
        byMonth[month, default: []]
    }

    static func make(
        index: YearInReviewIndex, club: YearInReviewClubReport, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        guard club.period == .selected, club.scope == index.scope, club.libraryRevision == index.libraryRevision,
              let year = index.selection(for: club.year), club.range == year.periods.selected else { return nil }
        return try project(index: index, year: club.year, selection: year.selected, member: nil,
                           count: club.totals.filmCount, peak: club.busiestMonths, checkpoint: checkpoint)
    }

    static func make(
        index: YearInReviewIndex, personal: YearInReviewPersonalReport, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        guard personal.period == .selected, personal.scope == index.scope,
              personal.libraryRevision == index.libraryRevision, index.memberIDs.contains(personal.memberID),
              let year = index.selection(for: personal.year), personal.range == year.periods.selected else { return nil }
        return try project(index: index, year: personal.year, selection: year.selected, member: personal.memberID,
                           count: personal.filmCount, peak: personal.busiestMonths, checkpoint: checkpoint)
    }

    private static func project(
        index: YearInReviewIndex, year: Int, selection: YearInReviewSlice, member: UUID?,
        count: Int, peak: YearInReviewLeaders<YearInReviewFrequency<Int>>, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        try checkpoint()
        let allowed = member.map { selection.byMember[$0, default: []] } ?? selection.filmIDs
        guard allowed.count == count else { return nil }
        var rows: [Int: [YearInReviewPosterFilm]] = [:]
        var months: [Int] = []
        var leaders: [Int] = []
        var total = 0
        for month in 1..<13 {
            try checkpoint()
            guard let ids = selection.byMonth[month] else { continue }
            var films: [YearInReviewPosterFilm] = []
            // Cancellable intersection, including personal text-only contributions.
            let candidates = ids.count <= allowed.count ? ids : allowed
            for id in candidates {
                try checkpoint()
                guard allowed.contains(id), ids.contains(id) else { continue }
                guard selection.filmIDs.contains(id), let film = index.films[id], film.id == id,
                      let day = index.calendar.day(of: film.watchedDate, year: year, month: month) else { return nil }
                if let member, film.contributions[member] == nil { return nil }
                let title = film.title.trimmingCharacters(in: .whitespacesAndNewlines)
                films.append(YearInReviewPosterFilm(id: id, title: title.isEmpty ? "Film ohne Titel" : title,
                                                    day: day, month: month))
            }
            guard !films.isEmpty else { continue }
            // Time of day and load order are not reliable viewing sequences.
            try films.sort { left, right in
                try checkpoint()
                if left.day != right.day { return left.day < right.day }
                return left.id.uuidString < right.id.uuidString
            }
            rows[month] = films
            months.append(month)
            total += films.count
            // The report caps examples, not its tie count. Extend the list
            // using its established winning frequency, without re-ranking.
            if films.count == peak.examples.first?.filmCount { leaders.append(month) }
        }
        try checkpoint()
        guard total == count, leaders.count == peak.count,
              count == 0 || !leaders.isEmpty else { return nil }
        let opening = YearInReviewOpeningSelection.posters(months: months, byMonth: rows)
        return Self(opening: opening, months: months, leaders: leaders, byMonth: rows)
    }
}
