import Foundation

/// Film facts live in a single dictionary. Slices contain only local IDs.
nonisolated struct YearInReviewSlice: Equatable, Sendable {
    private(set) var filmIDs: Set<UUID> = []
    private(set) var byMonth: [Int: Set<UUID>] = [:]
    private(set) var byMember: [UUID: Set<UUID>] = [:]

    mutating func insert(_ film: YearInReviewFilm, month: Int) {
        filmIDs.insert(film.id)
        byMonth[month, default: []].insert(film.id)
        for memberID in film.contributions.keys {
            byMember[memberID, default: []].insert(film.id)
        }
    }
}

nonisolated struct YearInReviewSelection: Equatable, Sendable {
    let periods: YearInReviewCalendar.Periods
    let selected: YearInReviewSlice
    let previous: YearInReviewSlice
}

nonisolated struct YearInReviewIndex: Equatable, Sendable {
    let scope: MovieTasteScope
    let libraryRevision: UInt64
    let memberIDs: Set<UUID>
    let calendar: YearInReviewCalendar
    let films: [UUID: YearInReviewFilm]
    let undatedFilmIDs: Set<UUID>
    let futureFilmIDs: Set<UUID>
    let years: [Int: YearInReviewSlice]
    let previousToDate: YearInReviewSlice

    var availableYears: [Int] { years.keys.sorted(by: >) }

    /// The previous calendar year can be empty, even when older films exist.
    func selection(for year: Int) -> YearInReviewSelection? {
        guard let selected = years[year], let periods = calendar.periods(for: year) else { return nil }
        let previous = year == calendar.currentYear ? previousToDate : (years[year - 1] ?? YearInReviewSlice())
        return YearInReviewSelection(periods: periods, selected: selected, previous: previous)
    }
}
