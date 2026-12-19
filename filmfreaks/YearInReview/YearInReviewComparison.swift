import Foundation

nonisolated enum YearInReviewComparisonRules {
    static let version = 1
    static let minimumFilms = 3

    static func hasSample(_ selected: Int, _ previous: Int) -> Bool {
        selected >= minimumFilms && previous >= minimumFilms
    }
}

nonisolated struct YearInReviewComparisonSample: Equatable, Sendable {
    let year: Int
    let range: Range<Date>
    let lastMonth: Int
    let lastDay: Int
    let filmCount: Int
    let numericFilmCount: Int
    let numericCount: Int
    let scoreSum: Double
    let coveredFilmCount: Int

    var average: Double? { numericCount > 0 ? scoreSum / Double(numericCount) : nil }
}

/// Both periods share one publication, roster and clock. A nil memberID means the club.
nonisolated struct YearInReviewComparison: Equatable, Sendable {
    let ruleVersion = YearInReviewComparisonRules.version
    let scope: MovieTasteScope
    let libraryRevision: UInt64
    let memberID: UUID?
    let isCurrentYear: Bool
    let selected: YearInReviewComparisonSample
    let previous: YearInReviewComparisonSample
    let genreShiftCount: Int
    let genreShifts: [YearInReviewGenreShift]

    var leapDayAdjusted: Bool {
        selected.lastMonth == 2 && selected.lastDay == 29 && previous.lastDay == 28
    }

    /// The current year may legitimately have no films yet.
    var filmDifference: Int? {
        previous.filmCount > 0 ? selected.filmCount - previous.filmCount : nil
    }

    var averageDifference: Double? {
        guard YearInReviewComparisonRules.hasSample(selected.numericFilmCount, previous.numericFilmCount),
              let value = selected.average, let reference = previous.average else { return nil }
        let difference = value - reference
        return abs(difference) <= YearInReviewClubRules.tolerance ? 0 : difference
    }

    var canCompareGenres: Bool {
        YearInReviewComparisonRules.hasSample(selected.coveredFilmCount, previous.coveredFilmCount)
    }
}
