import Foundation

nonisolated struct YearInReviewDispute: Equatable, Sendable {
    let film: YearInReviewPosterFilm
    let deviation: Double
    let voteCount: Int
    /// All individual numbers, sorted and anonymous, or none above the display limit.
    let votes: [Double]
}

nonisolated struct YearInReviewGenreScene: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let filmCount: Int
    let films: [YearInReviewPosterFilm]
}

nonisolated struct YearInReviewAward: Equatable, Sendable {
    let film: YearInReviewPosterFilm
    let rating: YearInReviewFilmRating
    let threeNines: Bool
}

/// Small, internal presentation facts for one selected club report. The choice
/// order is supplied by the run, never by a view update or an image callback.
nonisolated struct YearInReviewClubScenes: Equatable, Sendable {
    let disputes: [YearInReviewDispute]
    let disputeCount: Int
    let genres: [YearInReviewGenreScene]
    let genreCount: Int
    let coveredFilmCount: Int
    let awards: [YearInReviewAward]
    let awardCount: Int
    private let alternatives: [YearInReviewPosterFilm]

    func choices(solutionIndex: Int) -> [YearInReviewPosterFilm] {
        guard disputeCount == 1, let winner = disputes.first, alternatives.count == 2,
              solutionIndex >= 0, solutionIndex <= alternatives.count else { return [] }
        var result = alternatives
        result.insert(winner.film, at: solutionIndex)
        return result
    }

    /// Called only on the existing background job. The three leader sets and
    /// their exact counts come from the report, never a new ranking.
    static func make(
        index: YearInReviewIndex, report: YearInReviewClubReport, calendar: YearInReviewFilmCalendar,
        source: YearInReviewSource, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        try checkpoint()
        guard report.period == .selected, report.scope == index.scope, source.scope == index.scope,
              report.libraryRevision == index.libraryRevision, source.libraryRevision == index.libraryRevision,
              let selection = index.selection(for: report.year), selection.periods.selected == report.range,
              selection.selected.filmIDs.count == report.totals.filmCount,
              report.genres.filmCount == report.totals.filmCount else { return nil }

        var rows = YearInReviewClubRows(report: report)
        for month in calendar.months {
            let films = calendar.films(in: month)
            guard let ids = selection.selected.byMonth[month], ids.count == films.count else { return nil }
            for poster in films {
                try checkpoint()
                guard ids.contains(poster.id), let film = index.films[poster.id],
                      film.id == poster.id, poster.month == month,
                      try rows.append(film: film, poster: poster, checkpoint: checkpoint) else { return nil }
            }
        }
        try checkpoint()
        guard rows.count == report.totals.filmCount,
              let genres = rows.collage(for: report.genres) else { return nil }
        let disputes = report.mostDivisive.examples.compactMap { rows.disputes[$0.filmID] }
        let awards = report.bestRated.examples.compactMap { rows.awards[$0.filmID] }
        let limit = YearInReviewClubRules.exampleLimit
        guard disputes.count == min(limit, report.mostDivisive.count),
              genres.count == min(limit, report.genres.mostFrequent.count),
              awards.count == min(limit, report.bestRated.count) else { return nil }
        var alternatives: [YearInReviewPosterFilm] = []
        if report.mostDivisive.count == 1, let winner = disputes.first, rows.candidates.count >= 2 {
            alternatives = try YearInReviewQuizPair.select(
                for: winner.film, candidates: rows.candidates, source: source, checkpoint: checkpoint
            )
        }
        // A stale calendar could contain these same UUIDs and month counts.
        // Reconfirm the bounded visible labels against this exact index.
        let examples = disputes.map(\.film) + awards.map(\.film) + genres.flatMap(\.films)
        for poster in examples + alternatives {
            try checkpoint()
            guard let film = index.films[poster.id],
                  index.calendar.day(of: film.watchedDate, year: report.year, month: poster.month) == poster.day
            else { return nil }
            let title = film.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard poster.title == (title.isEmpty ? "Film ohne Titel" : title) else { return nil }
        }
        try checkpoint()
        return Self(
            disputes: disputes, disputeCount: report.mostDivisive.count,
            genres: genres, genreCount: report.genres.mostFrequent.count,
            coveredFilmCount: report.genres.coveredFilmCount,
            awards: awards, awardCount: report.bestRated.count, alternatives: alternatives
        )
    }
}
