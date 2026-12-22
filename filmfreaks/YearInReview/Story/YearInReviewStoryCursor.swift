import Foundation

/// One ephemeral run per opening. Every accepted chapter transition
/// replaces its controls, even a replay or an immediate A to B to A.
nonisolated struct YearInReviewStoryCursor: Equatable, Sendable {
    typealias Scene = YearInReviewStoryScene

    private(set) var scene: Scene?
    private(set) var chaptersOpen = false
    private(set) var token = UUID()
    private(set) var numbersRequest: UUID?
    private(set) var reelID = UUID()
    private(set) var month: Int?
    private(set) var page = 0
    private(set) var creditPosition = YearInReviewCreditPosition()
    private(set) var animateFan = false
    private(set) var quizRun: YearInReviewQuizRun

    init(solutionPosition: Int = 1) {
        quizRun = YearInReviewQuizRun(position: solutionPosition)
    }

    mutating func reset(to destination: Scene? = nil, numbers: Bool = false, premiere: Bool = false) {
        scene = destination
        chaptersOpen = false
        token = UUID()
        numbersRequest = numbers ? token : nil
        reelID = UUID()
        month = nil
        page = 0
        creditPosition = YearInReviewCreditPosition()
        animateFan = premiere && destination == .opening
        if destination == nil { quizRun = YearInReviewQuizRun(position: quizRun.position) }
    }

    /// Retire interactive controls, preserving the round for a valid return
    /// within this same report. A source change calls reset() instead.
    func retiringControls() -> Self {
        var result = self
        result.reset(to: scene)
        result.creditPosition = creditPosition
        return result
    }

    /// The read interruption itself already retired the visible controls.
    /// Re-reading that same failed gate must not retire the new Retry button.
    mutating func clearPosition() {
        if scene != nil || numbersRequest != nil { reset() }
    }

    /// Chapter buttons are also directly available in the regular-width index.
    /// No wraparound, implicit page numbers or transitions behind the index.
    func moving(_ action: YearInReviewStoryAction, in scenes: [Scene],
                token expected: UUID) -> Self? {
        guard token == expected, let scene, let position = scenes.firstIndex(of: scene) else { return nil }
        var result = self
        switch action {
        case .jump(let target):
            guard scenes.contains(target) else { return nil }
            result.reset(to: target)
        case .showChapters where !chaptersOpen:
            result.reset(to: scene)
            result.chaptersOpen = true
        case .hideChapters where chaptersOpen:
            result.reset(to: scene)
        case .next where !chaptersOpen && position + 1 < scenes.count:
            result.reset(to: scenes[position + 1])
        case .previous where !chaptersOpen && position > 0:
            result.reset(to: scenes[position - 1])
        case .restart where !chaptersOpen:
            result.reset(to: scenes.first, premiere: true)
            result.quizRun = quizRun.replaying()
            return result
        default:
            return nil
        }
        result.month = month
        result.page = page
        result.creditPosition = creditPosition
        return result
    }

    func choosingCredit(_ action: YearInReviewStoryAction, on page: YearInReviewStoryPage) -> Self? {
        guard scene == .credits, page.scene == .credits, page.perspective == .personal,
              !chaptersOpen, !page.chaptersOpen, page.token == token, page.reel.token == reelID,
              let next = page.reel.credits?.selecting(action, token: reelID) else { return nil }
        var result = self
        result.creditPosition = next
        result.reelID = UUID()
        return result
    }

    func answering(_ action: YearInReviewStoryAction, on page: YearInReviewStoryPage,
                   club: YearInReviewClubScenes) -> Self? {
        guard case .answerQuiz(let guess, let control) = action, control == reelID,
              page.token == token, page.reel.token == control, page.perspective == .club,
              scene == .quiz, page.scene == .quiz, !chaptersOpen, !page.chaptersOpen,
              !quizRun.answered, let quiz = page.quiz, !quiz.revealed,
              quiz.choices == club.choices(solutionIndex: quizRun.position),
              club.disputeCount == 1, let winner = club.disputes.first else { return nil }
        if let guess, !quiz.choices.contains(where: { $0.id == guess }) { return nil }
        var result = self
        result.quizRun.reveal(guess: guess, winner: winner.film.id)
        result.token = UUID()
        result.reelID = UUID()
        return result
    }

    func recalling(_ action: YearInReviewStoryAction, on page: YearInReviewStoryPage,
                   personal: YearInReviewPersonalScenes) -> Self? {
        guard scene == .memory, page.scene == .memory, page.perspective == .personal,
              !chaptersOpen, !page.chaptersOpen, page.token == token, page.reel.token == reelID,
              let memory = page.memory, let first = personal.gaps.first,
              memory.film == first.film, let verdict = first.verdict else { return nil }
        var result = self
        switch action {
        case .answerMemory(let guess, let control):
            guard control == reelID, !memory.revealed, !quizRun.answered,
                  memory.choices == personal.choices(solutionIndex: quizRun.position) else { return nil }
            if let guess, !memory.choices.contains(guess) { return nil }
            result.quizRun.reveal(guess: guess, winner: verdict)
        case .retryMemory(let control):
            guard control == reelID, quizRun.answered, memory.canRetry else { return nil }
            result.quizRun = quizRun.replaying()
        default:
            return nil
        }
        result.token = UUID()
        result.reelID = UUID()
        return result
    }

    /// Month, page and their actions change together without rebuilding the
    /// vertical scroll view or replaying the opening animation.
    func selecting(_ action: YearInReviewStoryAction, on reel: YearInReviewReel) -> Self? {
        guard scene == .calendar, !chaptersOpen, reel.token == reelID,
              let current = reel.month else { return nil }
        var result = self
        switch action {
        case .selectMonth(let next, let id):
            guard id == reelID, reel.months.contains(next), current != next else { return nil }
            result.month = next
            result.page = 0
        case .selectFilmPage(let next, let id):
            guard id == reelID, next >= 0, next < reel.pageCount, next != reel.pageIndex else { return nil }
            result.month = current
            result.page = next
        default: return nil
        }
        result.reelID = UUID()
        return result
    }
}
