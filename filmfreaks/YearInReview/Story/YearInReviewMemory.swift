import Foundation

/// Before the reveal the view receives only the film, the tie size and three
/// equally labelled alternatives. The original score stays with the owner.
nonisolated struct YearInReviewMemory: Equatable, Sendable {
    let film: YearInReviewPosterFilm
    let gapCount: Int
    let choices: [Int]
    let revealed: Bool
    let correct: Bool?
    let canRetry: Bool

    init?(personal: YearInReviewPersonalScenes, run: YearInReviewQuizRun) {
        guard let first = personal.gaps.first else { return nil }
        let options = personal.choices(solutionIndex: run.position)
        film = first.film
        gapCount = personal.gapCount
        revealed = options.count != 3 || run.answered
        choices = revealed ? [] : options
        canRetry = run.answered && options.count == 3
        correct = canRetry ? run.correct : nil
    }
}
