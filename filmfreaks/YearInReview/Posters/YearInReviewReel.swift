import Foundation

/// A bounded slice for the current rendering. No image paths, source movies
/// or entire month arrays travel to the SwiftUI hierarchy.
nonisolated struct YearInReviewReel: Equatable, Sendable {
    nonisolated enum Location: Equatable, Sendable {
        case entry, opening, calendar, quiz, genres, award, memory, twin, credits, personalAward, hidden
    }

    let location: Location
    let token: UUID
    let animateFan: Bool
    let distinguishPosters: Bool
    let films: [YearInReviewPosterFilm]
    let months: [Int]
    let leaders: [Int]
    let month: Int?
    let monthFilmCount: Int
    let pageIndex: Int
    let pageCount: Int
    let credits: YearInReviewCreditPage?

    init?(calendar: YearInReviewFilmCalendar, cursor: YearInReviewStoryCursor,
          club: YearInReviewClubScenes? = nil, quiz: YearInReviewQuiz? = nil,
          personal: YearInReviewPersonalScenes? = nil, memory: YearInReviewMemory? = nil,
          creditPage: YearInReviewCreditPage? = nil) {
        guard !calendar.opening.isEmpty, let first = calendar.leaders.first else { return nil }
        token = cursor.reelID
        months = calendar.months
        leaders = calendar.leaders
        switch (cursor.scene, cursor.chaptersOpen) {
        case (_, true), (.finale, false): location = .hidden
        case (nil, false): location = .entry
        case (.opening, false): location = .opening
        case (.calendar, false): location = .calendar
        case (.quiz, false): location = .quiz
        case (.genres, false): location = .genres
        case (.award, false): location = .award
        case (.memory, false): location = .memory
        case (.twin, false): location = .twin
        case (.credits, false): location = .credits
        case (.personalAward, false): location = .personalAward
        }
        credits = location == .credits ? creditPage : nil
        animateFan = location == .opening && cursor.animateFan
        distinguishPosters = location == .quiz && quiz?.revealed == false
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
            switch location {
            case .quiz:
                guard let quiz else { return nil }
                if quiz.revealed {
                    guard let club, !club.disputes.isEmpty else { return nil }
                    films = club.disputes.map(\.film)
                } else {
                    guard quiz.choices.count == 3 else { return nil }
                    films = quiz.choices
                }
            case .genres:
                guard let club, !club.genres.isEmpty else { return nil }
                var ids: Set<UUID> = []
                let images = club.genres.flatMap(\.films).filter { ids.insert($0.id).inserted }
                guard !images.isEmpty, images.count <= 5 else { return nil }
                films = images
            case .award:
                guard let club, !club.awards.isEmpty else { return nil }
                films = club.awards.map(\.film)
            case .memory:
                guard let memory else { return nil }
                if memory.revealed {
                    guard let personal, personal.gaps.first?.film == memory.film else { return nil }
                    films = personal.gaps.map(\.film)
                } else {
                    films = [memory.film]
                }
            case .twin:
                guard let personal, !personal.twins.isEmpty else { return nil }
                films = []
            case .credits:
                guard let creditPage, !creditPage.films.isEmpty else { return nil }
                films = creditPage.films
            case .personalAward:
                guard let personal, !personal.awards.isEmpty else { return nil }
                films = personal.awards.map(\.film)
            case .hidden: films = []
            case .entry, .opening: films = calendar.opening
            case .calendar: return nil
            }
            month = nil
            monthFilmCount = 0
            pageIndex = 0
            pageCount = 0
        }
    }

    var permitsExplicitLoad: Bool { location != .entry && location != .hidden && !films.isEmpty }
}
