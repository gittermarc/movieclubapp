import Foundation

/// A temporary equality check for the original, in-memory publication.
/// A missing key says nothing about whether two films share a picture.
nonisolated struct YearInReviewQuizArtwork: Equatable, Sendable {
    let posterPath: String?
    let tmdbID: Int?

    func conflicts(with other: Self) -> Bool {
        if let posterPath, posterPath == other.posterPath { return true }
        return tmdbID != nil && tmdbID == other.tmdbID
    }
}

/// Before the reveal only the three alternatives go to the question view.
/// No correct identifier, artist, member, or score belongs in that presentation.
nonisolated struct YearInReviewQuiz: Equatable, Sendable {
    let choices: [YearInReviewPosterFilm]
    let revealed: Bool
    let correct: Bool?

    init(club: YearInReviewClubScenes, run: YearInReviewQuizRun) {
        let options = club.choices(solutionIndex: run.position)
        revealed = options.count != 3 || run.answered
        choices = revealed ? [] : options
        correct = options.isEmpty ? nil : run.correct
    }
}

/// One in-memory round. Keep only the outcome, never the chosen film or a score.
nonisolated struct YearInReviewQuizRun: Equatable, Sendable {
    let position: Int
    private(set) var answered = false
    private(set) var correct: Bool?

    init(position: Int) {
        self.position = position
    }

    func replaying() -> Self {
        Self(position: (position + 1) % 3)
    }

    mutating func reveal<Answer: Equatable>(guess: Answer?, winner: Answer) {
        guard !answered else { return }
        answered = true
        correct = guess.map { $0 == winner }
    }
}
