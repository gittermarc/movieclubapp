import Foundation
import Combine

/// One presentation owns exactly one editable draft, including late save cleanup.
@MainActor
final class MovieRatingFlowSession: ObservableObject {
    let request: MovieRatingFlowRequest
    let editor: RatingDraftEditor
    @Published private(set) var feedbackText: String?
    @Published private(set) var shouldDismiss = false
    @Published private(set) var isSelectingMember = false
    @Published private(set) var memberSelectionError: String?
    @Published private(set) var resumeUnavailableMessage: String?
    private let resumeAdmission: (@MainActor () -> Bool)?
    private var didAdmitResume = false
    private var editorObservation: AnyCancellable?

    init(request: MovieRatingFlowRequest, draftStore: RatingDraftStore? = nil,
         resumeAdmission: (@MainActor () -> Bool)? = nil) {
        self.request = request
        self.resumeAdmission = resumeAdmission
        self.editor = RatingDraftEditor(store: draftStore)
        editorObservation = editor.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    func isCurrent(movieStore: MovieStore, userStore: UserStore) -> Bool {
        !shouldDismiss && resumeUnavailableMessage == nil
            && (request.resumeDraft == nil || didAdmitResume || resumeAdmission?() == true)
            && request.writeContext == movieStore.ratingWriteContext
            && RatingDraftKey.canonicalGroupId(userStore.currentGroupId)
                == RatingDraftKey.canonicalGroupId(request.writeContext.groupId)
    }

    func movie(in store: MovieStore) -> Movie? {
        guard !shouldDismiss, resumeUnavailableMessage == nil,
              request.writeContext == store.ratingWriteContext,
              request.resumeDraft == nil || didAdmitResume || resumeAdmission?() == true else { return nil }
        return store.movies.first(where: { $0.id == request.movieId })
            ?? store.backlogMovies.first(where: { $0.id == request.movieId })
    }

    func context(movieStore: MovieStore, userStore: UserStore) -> RatingDraftEditorContext? {
        guard isCurrent(movieStore: movieStore, userStore: userStore) else { return nil }
        return RatingDraftContextResolver.context(
            groupId: movieStore.currentGroupId, userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser, members: userStore.users,
            movieId: request.movieId, writeContext: request.writeContext
        )
    }

    func submittedRating(movieStore: MovieStore, userStore: UserStore) -> Rating? {
        guard let context = context(movieStore: movieStore, userStore: userStore) else { return nil }
        return RatingDraftContextResolver.rating(
            in: movie(in: movieStore)?.ratings ?? [], reviewerId: context.key.reviewerId,
            reviewerName: context.reviewerName, members: userStore.users,
            baselineRatingID: editor.context == context ? editor.baselineRatingID : nil
        )
    }

    func activate(movieStore: MovieStore, userStore: UserStore) async {
        guard !Task.isCancelled else { return }
        let requiresAdmission = request.resumeDraft != nil && !didAdmitResume
        if requiresAdmission {
            guard resumeUnavailableMessage == nil, resumeAdmission?() == true,
                  request.resumeDraft?.summary.key.movieId == request.movieId,
                  request.resumeDraft?.scope.writeContext == request.writeContext else {
                rejectResume()
                return
            }
        }
        guard isCurrent(movieStore: movieStore, userStore: userStore) else {
            invalidate()
            return
        }
        let context = context(movieStore: movieStore, userStore: userStore)
        feedbackText = nil
        await editor.activate(
            context: context, submittedRating: submittedRating(movieStore: movieStore, userStore: userStore),
            isAvailable: movie(in: movieStore) != nil,
            isBacklog: movieStore.ratingEligibility(for: request.movieId) == .lockedUntilWatched
        )
        if requiresAdmission {
            guard !Task.isCancelled, resumeAdmission?() == true,
                  let selection = request.resumeDraft,
                  editor.context == context, editor.context?.key == selection.summary.key,
                  editor.hasDraft, editor.draftRevision == selection.summary.revision else {
                rejectResume()
                return
            }
            didAdmitResume = true
        }
        // Loading may reveal the stable Rating.id of a renamed legacy baseline.
        guard !Task.isCancelled, editor.context == context else { return }
        refresh(movieStore: movieStore, userStore: userStore)
    }

    func refresh(movieStore: MovieStore, userStore: UserStore) {
        guard resumeUnavailableMessage == nil else { return }
        guard isCurrent(movieStore: movieStore, userStore: userStore) else {
            invalidate()
            return
        }
        guard let context = context(movieStore: movieStore, userStore: userStore),
              editor.context == context else { return }
        editor.updateReviewerName(context.reviewerName)
        editor.refreshSubmittedRating(
            submittedRating(movieStore: movieStore, userStore: userStore),
            isAvailable: movie(in: movieStore) != nil,
            isBacklog: movieStore.ratingEligibility(for: request.movieId) == .lockedUntilWatched
        )
    }

    func invalidate() {
        guard !shouldDismiss else { return }
        checkpoint()
        feedbackText = nil
        editor.refreshSubmittedRating(nil, isAvailable: false, isBacklog: false)
        shouldDismiss = true
    }

    func checkpoint() { RatingDraftLifecycleCheckpoint.schedule(editor) }

    @discardableResult
    func close() async -> Bool { await RatingDraftLifecycleCheckpoint.flush(editor) }

    // Kept in an extension so presentation, activation and submission stay separate.
    func setFeedback(_ text: String?) { feedbackText = text }

    private func rejectResume() {
        resumeUnavailableMessage = "Dieser Entwurf ist inzwischen nicht mehr in diesem Profil verfügbar oder wurde geändert. Schließe die Ansicht und wähle den aktuellen Eintrag im Club."
        editor.refreshSubmittedRating(nil, isAvailable: false, isBacklog: false)
    }

    func beginMemberSelection() {
        memberSelectionError = nil
        isSelectingMember = true
    }

    func endMemberSelection(error: String?) {
        memberSelectionError = error
        isSelectingMember = false
    }
}
