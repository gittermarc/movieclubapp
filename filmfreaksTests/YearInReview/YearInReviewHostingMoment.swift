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
    case memory
    case gap(Int, retry: Bool)
    case twin(Int)
    case personalAward(Int)

    static func september(_ scene: YearInReviewStoryScene) -> Self? {
        switch scene {
        case .quiz: .question
        case .genres: .genres(1)
        case .award: .award(1)
        case .memory: .memory
        case .twin: .twin(1)
        case .personalAward: .personalAward(1)
        default: nil
        }
    }

    func verify(_ page: YearInReviewStoryPage) throws {
        try #require(!page.chaptersOpen)
        switch self {
        case .memory, .gap, .twin, .personalAward:
            try #require(page.perspective == .personal && page.club == nil && page.quiz == nil)
        default:
            try #require(page.perspective == .club && page.personal == nil && page.memory == nil)
        }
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
        case .memory:
            let memory = try #require(page.memory)
            try #require(page.scene == .memory && !memory.revealed && page.personal == nil)
            try #require(Set(memory.choices).count == 3 && page.reel.films == [memory.film])
        case .gap(let count, let retry):
            let memory = try #require(page.memory)
            let evidence = try #require(page.personal)
            try #require(page.scene == .memory && memory.revealed && memory.choices.isEmpty)
            try #require(memory.canRetry == retry && evidence.gapCount == count)
            try #require(evidence.gaps.count == min(3, count))
        case .twin(let count):
            let evidence = try #require(page.personal)
            try #require(page.scene == .twin && evidence.twinCount == count && page.reel.films.isEmpty)
            try #require(evidence.twins.count == min(3, count))
        case .personalAward(let count):
            let evidence = try #require(page.personal)
            try #require(page.scene == .personalAward && evidence.awardCount == count)
            try #require(evidence.awards.count == min(3, count))
        }
    }

    var actions: [YearInReviewLayoutPart] {
        switch self {
        case .question, .memory: [.storyChoice(0), .storyChoice(1), .storyChoice(2), .storyReveal]
        case .gap(_, true): [.storyRetryMemory]
        default: []
        }
    }

    var texts: [YearInReviewLayoutPart] {
        switch self {
        case .question:
            return [.storyChoiceTitle(0), .storyChoiceTitle(1), .storyChoiceTitle(2)]
        case .memory: return []
        case .answer(let count), .genres(let count), .award(let count),
             .gap(let count, _), .twin(let count), .personalAward(let count):
            return (0..<min(3, count)).map { YearInReviewLayoutPart.storyResult($0) }
        }
    }
}
#endif
