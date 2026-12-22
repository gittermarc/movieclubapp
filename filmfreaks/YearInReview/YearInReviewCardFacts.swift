import Foundation

/// Reduce each perspective independently before presenting any choices.
/// The same three-person floor never applies to a person's own mean.
nonisolated struct YearInReviewCardFacts {
    let perspective: YearInReviewPerspective
    let filmCount: Int
    private(set) var winnerID: UUID?
    private(set) var candidates: [YearInReviewCardOption: YearInReviewCardHighlight] = [:]

    init(club: YearInReviewSnapshot) {
        let report = club.report
        perspective = .club
        filmCount = report.totals.filmCount
        addFrequencies(months: report.busiestMonths, genres: report.genres.mostFrequent)
        if report.numericMemberCount >= 3 {
            addAverage(report.totals.average, numbers: report.totals.numericCount, films: report.numericFilmCount)
        }
        let leaders = report.bestRated
        if leaders.count == 1, let winner = leaders.examples.first,
           winner.rating?.isEligible == true {
            addTitle(club.filmTitles[winner.filmID], id: winner.filmID)
        }
    }

    init(personal: YearInReviewPersonalSnapshot) {
        let report = personal.report
        perspective = .personal
        filmCount = report.filmCount
        addFrequencies(months: report.busiestMonths, genres: report.genres.mostFrequent)
        // PR01 supplies at most one numeric contribution per profile and film.
        addAverage(report.average, numbers: report.numericCount, films: report.numericCount)
        let leaders = report.bestRated
        if report.numericCount >= 2, leaders.count == 1, let winner = leaders.examples.first {
            addTitle(personal.filmTitles[winner.filmID], id: winner.filmID)
        }
    }

    private typealias Frequencies = YearInReviewLeaders<YearInReviewFrequency<Int>>

    private mutating func addFrequencies(months: Frequencies, genres: Frequencies) {
        if months.count == 1, let month = months.examples.first, month.filmCount > 0,
           (1..<13).contains(month.id) {
            candidates[.month] = .month(number: month.id, filmCount: month.filmCount)
        }
        if genres.count == 1, let genre = genres.examples.first, genre.filmCount > 0,
           let entry = MovieSelectionGenre.catalog.first(where: { $0.id == genre.id }) {
            candidates[.genre] = .genre(name: entry.name, filmCount: genre.filmCount)
        }
    }

    private mutating func addAverage(_ value: Double?, numbers: Int, films: Int) {
        guard films >= 3, films <= filmCount, numbers >= films, let value, value.isFinite else { return }
        candidates[.average] = .average(value: value, numericCount: numbers, filmCount: films)
    }

    private mutating func addTitle(_ title: String?, id: UUID) {
        guard let title, YearInReviewCardTitle.isAllowed(title) else { return }
        winnerID = id
        candidates[.title] = .title(title)
    }
}
