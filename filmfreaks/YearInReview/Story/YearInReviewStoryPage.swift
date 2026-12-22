import Foundation

nonisolated enum YearInReviewStoryScene: String, Hashable, Sendable {
    case opening, calendar, quiz, genres, award, finale

    var title: String {
        switch self {
        case .opening: "Vorspann"
        case .calendar: "Filmkalender"
        case .quiz: "Geteilte Meinungen"
        case .genres: "Unsere Filmwelt"
        case .award: "Auszeichnung"
        case .finale: "Jahreskarte"
        }
    }
}

nonisolated enum YearInReviewStoryAction: Equatable, Sendable {
    case next, previous, restart
    case showChapters, hideChapters, jump(YearInReviewStoryScene)
    case changePerspective, openCard, close, allNumbers
    case selectMonth(Int, token: UUID)
    case selectFilmPage(Int, token: UUID)
    case answerQuiz(UUID?, token: UUID)
}

/// A single rendering. Neither a source nor a permission to select another year.
nonisolated struct YearInReviewStoryPage: Equatable, Sendable {
    let year: Int
    let perspective: YearInReviewPerspective
    let filmCount: Int
    let highlightCount: Int
    let canChangePerspective: Bool
    let scenes: [YearInReviewStoryScene]
    let scene: YearInReviewStoryScene
    let chaptersOpen: Bool
    let token: UUID
    let cutoff: String
    let activeMemberCount: Int
    let reel: YearInReviewReel
    let club: YearInReviewClubScenes?
    let quiz: YearInReviewQuiz?
}

/// Derive the sequence only from the selected period. A text contribution
/// counts for personal films but never implies a numeric score or attendance.
nonisolated struct YearInReviewStoryFacts: Equatable, Sendable {
    let films: Int
    let highlight: Int
    let scenes: [YearInReviewStoryScene]

    init?(club: YearInReviewClubReport, perspective: YearInReviewPerspective,
          profile: UUID?, personal: YearInReviewPersonalReport?, canOpenCard: Bool) {
        guard club.period == .selected, club.totals.filmCount > 0 else { return nil }
        switch perspective {
        case .club:
            films = club.totals.filmCount
            highlight = club.totals.contributionCount
        case .personal:
            guard let personal, personal.memberID == profile, personal.year == club.year,
                  personal.period == .selected, personal.range == club.range,
                  personal.libraryRevision == club.libraryRevision, personal.scope == club.scope,
                  personal.filmCount > 0 else { return nil }
            films = personal.filmCount
            highlight = personal.numericCount
        }
        // Every dated film has an admitted month, even without a single rating.
        var available: [YearInReviewStoryScene] = [.opening, .calendar]
        if perspective == .club {
            if club.mostDivisive.count > 0 { available.append(.quiz) }
            if club.genres.mostFrequent.count > 0 { available.append(.genres) }
            if club.bestRated.count > 0 { available.append(.award) }
        }
        if canOpenCard { available.append(.finale) }
        scenes = available
    }
}
