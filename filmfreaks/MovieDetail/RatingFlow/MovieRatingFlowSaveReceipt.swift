import Foundation

/// Local acceptance alone is not permission to leave a visible editor.
nonisolated struct MovieRatingFlowSaveReceipt: Equatable, Sendable {
    let sessionID: UUID
    let operationID: UUID
    let submission: RatingDraftSubmission
    let inputRevision: UUID
    let profileRevision: UUID
    let memberGroupActivationID: UUID
    let result: MovieRatingSaveResult
}

nonisolated struct MovieRatingFlowSaveAttempt: Sendable {
    let result: MovieRatingSaveResult?
    let receipt: MovieRatingFlowSaveReceipt?

    init(_ result: MovieRatingSaveResult? = nil, receipt: MovieRatingFlowSaveReceipt? = nil) {
        self.result = result
        self.receipt = receipt
    }
}
