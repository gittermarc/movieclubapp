import Foundation
import Testing
@testable import filmfreaks

struct MovieRatingEditorSaveTokenTests {
    private let movieID = UUID()
    private let reviewerID = UUID()
    private let revision = UUID()
    private let activationID = UUID()

    private var context: MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: "group-a", activationID: activationID)
    }

    private var token: MovieRatingEditorSaveToken {
        MovieRatingEditorSaveToken(
            context: context, movieID: movieID, reviewerID: reviewerID, draftRevision: revision
        )
    }

    @Test func acceptedSaveCanMarkOnlyItsExactDraftSaved() {
        #expect(token.matches(context: context, movieID: movieID, reviewerID: reviewerID, draftRevision: revision))
        #expect(MovieRatingSaveResult.saved.isLocallyAccepted)
        #expect(MovieRatingSaveResult.savedPendingSync.isLocallyAccepted)
    }

    @Test func editWhileSavingKeepsNewDraftUnsaved() {
        let newerRevision = UUID()
        #expect(token.matches(context: context, movieID: movieID, reviewerID: reviewerID, draftRevision: newerRevision) == false)
    }

    @Test func revertingTheTextIsStillANewerEdit() {
        // The UI issues a fresh revision on both edits, even when text becomes equal again.
        let firstEditRevision = UUID()
        let revertedEditRevision = UUID()
        #expect(firstEditRevision != revertedEditRevision)
        #expect(token.matches(context: context, movieID: movieID, reviewerID: reviewerID, draftRevision: revertedEditRevision) == false)
    }

    @Test func groupSwitchSuppressesOldFeedback() {
        let nextContext = MovieRatingWriteContext(groupId: "group-b", activationID: UUID())
        #expect(token.matches(context: nextContext, movieID: movieID, reviewerID: reviewerID, draftRevision: revision) == false)
    }

    @Test func leavingAndReenteringTheSameGroupSuppressesOldFeedback() {
        let nextActivation = MovieRatingWriteContext(groupId: "group-a", activationID: UUID())
        #expect(token.matches(context: nextActivation, movieID: movieID, reviewerID: reviewerID, draftRevision: revision) == false)
    }

    @Test func profileSwitchSuppressesOldFeedback() {
        #expect(token.matches(context: context, movieID: movieID, reviewerID: UUID(), draftRevision: revision) == false)
        #expect(token.matches(context: context, movieID: movieID, reviewerID: nil, draftRevision: revision) == false)
    }

    @Test func movieSwitchSuppressesOldFeedback() {
        #expect(token.matches(context: context, movieID: UUID(), reviewerID: reviewerID, draftRevision: revision) == false)
    }

    @Test func failedOrForbiddenSaveCannotMarkInputsSaved() {
        #expect(MovieRatingSaveResult.localFailure(message: "Datenträger voll").isLocallyAccepted == false)
        #expect(MovieRatingSaveResult.notAllowed(message: "Backlog").isLocallyAccepted == false)
    }

    @Test func offlineSaveUsesAcceptedPendingFeedback() {
        #expect(MovieRatingSaveResult.savedPendingSync.feedbackText == "Bewertung gespeichert – Synchronisierung ausstehend")
        #expect(MovieRatingSaveResult.saved.feedbackText == "Bewertung gespeichert")
    }

    @Test func localFailureDoesNotClaimASuccessfulSave() {
        let failure = MovieRatingSaveResult.localFailure(message: " Datenträger voll ")
        #expect(failure.feedbackText == "Bewertung konnte nicht gespeichert werden – Datenträger voll")
        #expect(MovieRatingSaveResult.localFailure(message: " ").feedbackText == "Bewertung konnte nicht gespeichert werden")
    }
}
