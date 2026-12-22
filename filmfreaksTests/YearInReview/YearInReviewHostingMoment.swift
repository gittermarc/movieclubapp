#if DEBUG && targetEnvironment(simulator)
import Testing
@testable import filmfreaks

/// Counts refer to the full tie, not the number of examples in the view.
/// Questions must not expose any of the answer roles, even off-screen.
@MainActor
enum YearInReviewHostingMoment {
    case question
    case answer(Int)
    case genres(Int)
    case award(Int)

    static func september(_ scene: YearInReviewStoryScene) -> Self? {
        switch scene {
        case .quiz: .question
        case .genres: .genres(1)
        case .award: .award(1)
        default: nil
        }
    }

    func verify(_ page: YearInReviewStoryPage) throws {
        try #require(page.perspective == .club && !page.chaptersOpen)
        switch self {
        case .question:
            let quiz = try #require(page.quiz)
            try #require(page.scene == .quiz && !quiz.revealed && quiz.correct == nil)
            try #require(quiz.choices.count == 3 && page.reel.films == quiz.choices)
            try #require(page.club == nil)
        case .answer(let count):
            let club = try #require(page.club)
            let quiz = try #require(page.quiz)
            try #require(page.scene == .quiz && quiz.revealed && quiz.choices.isEmpty)
            try #require(club.disputeCount == count && club.disputes.count == min(3, count))
        case .genres(let count):
            let club = try #require(page.club)
            try #require(page.scene == .genres && club.genreCount == count)
            try #require(club.genres.count == min(3, count))
        case .award(let count):
            let club = try #require(page.club)
            try #require(page.scene == .award && club.awardCount == count)
            try #require(club.awards.count == min(3, count))
        }
    }

    var actions: [YearInReviewLayoutPart] {
        guard case .question = self else { return [] }
        return [.storyChoice(0), .storyChoice(1), .storyChoice(2), .storyReveal]
    }

    var texts: [YearInReviewLayoutPart] {
        switch self {
        case .question:
            return [.storyChoiceTitle(0), .storyChoiceTitle(1), .storyChoiceTitle(2)]
        case .answer(let count), .genres(let count), .award(let count):
            return (0..<min(3, count)).map { YearInReviewLayoutPart.storyResult($0) }
        }
    }
}
#endif
