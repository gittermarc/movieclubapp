#if DEBUG
import Foundation

extension AppShellUITestFixture {
    func captureDraftContinuation() {
        guard let context = clubHomeModel.inputProvider?().context else { return }
        let snapshot = continuationCatalog.snapshot
        guard continuationCatalog.isCurrent(snapshot),
              let summary = snapshot.summaries.first(where: { $0.key.movieId == Self.movieID }),
              let selection = ClubRatingDraftSelection(context: context, catalog: snapshot, summary: summary) else { return }
        capturedDraftAction = ClubHomeActionRequest(context: context, action: .resumeRating(selection))
    }

    func executeDraftContinuation() {
        guard let capturedDraftAction else { return }
        shellState.request(.club(capturedDraftAction))
    }

    func removeCapturedDraft() {
        guard let action = capturedDraftAction, case .resumeRating(let selection) = action.action,
              let revision = selection.summary.revision else { return }
        Task {
            do { _ = try await draftStore.remove(key: selection.summary.key, matchingRevision: revision) }
            catch { continuationPreparationError = error.localizedDescription }
        }
    }

    func roundtripDraftProfile() {
        let original = userStore.selectedUser
        userStore.selectedUser = Self.members.first { $0.id != original?.id }
        userStore.selectedUser = original
    }

    func roundtripDraftGroup() { switchGroup(); switchGroup() }

    func openOtherDraftEditor() {
        shellState.request(.rating(MovieRatingFlowRequest(movieId: Self.ratedMovieID,
            writeContext: movieStore.ratingWriteContext, entry: .ownRating)))
    }
}
#endif
