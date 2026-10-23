internal import SwiftUI

extension AppShellView {
    func resolveHomeAction(_ request: ClubHomeActionRequest) -> ClubHomeActionResolver.Resolution {
        let snapshot = ratingDraftCatalog.snapshot
        return ClubHomeActionResolver.resolve(request, input: clubHomeModel.inputProvider?(),
            drafts: ratingDraftCatalog.isCurrent(snapshot) ? snapshot : nil)
    }

    /// Called at the tap and again at both existing handoff boundaries.
    func admitDraftCommand(_ intent: AppNavigationIntent) -> Bool {
        guard case .club(let request) = intent else { return true }
        switch request.action {
        case .resumeRating, .ratingDrafts:
            if case .unavailable(let message) = resolveHomeAction(request) {
                navigation.feedbackMessage = message
                clubHomeModel.refresh()
                return false
            }
            return true
        default: return true
        }
    }

    /// SwiftUI may construct a host after the shell has resolved its target.
    /// Keep the original metadata rights through the editor's asynchronous load.
    func draftResumeAdmission(for request: MovieRatingFlowRequest) -> (@MainActor () -> Bool)? {
        guard let selection = request.resumeDraft else { return nil }
        return {
            guard hasAppeared, navigation.context == request.writeContext,
                  movieStore.ratingWriteContext == request.writeContext else { return false }
            let action = ClubHomeActionRequest(context: selection.context, action: .resumeRating(selection))
            if case .navigate(.rating) = resolveHomeAction(action) { return true }
            return false
        }
    }
}
