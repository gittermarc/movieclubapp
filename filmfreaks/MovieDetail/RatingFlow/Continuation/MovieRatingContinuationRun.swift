import Foundation

/// A finite window-owned selection, never a persisted domain or sync queue.
nonisolated struct MovieRatingContinuationRun: Equatable, Sendable {
    let id: UUID
    let context: ClubHomeContext
    let memberGroupActivationID: UUID
    var remainingIDs: [UUID]
    var currentRequestID: UUID?
    var currentMovieID: UUID?
}

nonisolated struct MovieRatingContinuationPresentation: Equatable, Sendable {
    let remainingCount: Int
    let isRunning: Bool
    let isBusy: Bool

    var actionTitle: String { remainingCount == 0 ? "Speichern & abschließen" : "Speichern & weiter" }
    var progressText: String {
        remainingCount == 0 ? "Letzte Bewertung in diesem Durchlauf"
            : "Danach noch \(remainingCount) \(remainingCount == 1 ? "Bewertung" : "Bewertungen")"
    }
}
