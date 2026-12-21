import Foundation

/// A bounded slice for the current rendering. No image paths, source movies
/// or entire month arrays travel to the SwiftUI hierarchy.
nonisolated struct YearInReviewReel: Equatable, Sendable {
    nonisolated enum Location: Equatable, Sendable { case entry, opening, calendar, hidden }

    let location: Location
    let token: UUID
    let animateFan: Bool
    let films: [YearInReviewPosterFilm]
    let months: [Int]
    let leaders: [Int]
    let month: Int?
    let monthFilmCount: Int
    let pageIndex: Int
    let pageCount: Int

    init?(calendar: YearInReviewFilmCalendar, cursor: YearInReviewStoryCursor) {
        guard !calendar.opening.isEmpty, let first = calendar.leaders.first else { return nil }
        token = cursor.reelID
        months = calendar.months
        leaders = calendar.leaders
        switch (cursor.scene, cursor.chaptersOpen) {
        case (_, true), (.finale, false): location = .hidden
        case (nil, false): location = .entry
        case (.opening, false): location = .opening
        case (.calendar, false): location = .calendar
        }
        animateFan = location == .opening && cursor.animateFan
        if location == .calendar {
            let selected = cursor.month ?? first
            let rows = calendar.films(in: selected)
            let count = rows.count
            let pages = count / 3 + (count.isMultiple(of: 3) ? 0 : 1)
            guard cursor.page >= 0, cursor.page < pages else { return nil }
            films = Array(rows.dropFirst(cursor.page * 3).prefix(3))
            month = selected
            monthFilmCount = count
            pageIndex = cursor.page
            pageCount = pages
        } else {
            films = location == .hidden ? [] : calendar.opening
            month = nil
            monthFilmCount = 0
            pageIndex = 0
            pageCount = 0
        }
    }

    var permitsExplicitLoad: Bool { location == .opening || location == .calendar }
}
