internal import SwiftUI
internal import UIKit

/// Stable sheet content, presented by detail or Content routing above list rows.
@MainActor
struct MovieRatingFlowHost: View {
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session: MovieRatingFlowSession
    private let uiDefaults: UserDefaults

    init(request: MovieRatingFlowRequest, draftStore: RatingDraftStore? = nil, uiDefaults: UserDefaults = DataSafetyRuntime.defaults) {
        _session = StateObject(wrappedValue: MovieRatingFlowSession(request: request, draftStore: draftStore))
        self.uiDefaults = uiDefaults
    }

    var body: some View {
        Group {
            if let movie = session.movie(in: movieStore) {
                MovieRatingsSheetView(
                    movie: .constant(movie), draftEditor: session.editor,
                    isEditorContextCurrent: session.editor.context == currentContext,
                    saveFeedbackText: session.feedbackText,
                    onClose: { await session.close() }, entry: session.request.entry,
                    onEdit: { session.setFeedback(nil) },
                    eligibleMembers: session.eligibleMembers(movieStore: movieStore, userStore: userStore),
                    onSelectMember: { id in
                        await session.selectMember(id: id, movieStore: movieStore, userStore: userStore)
                    },
                    isSelectingMember: session.isSelectingMember,
                    memberSelectionError: session.memberSelectionError,
                    uiDefaults: uiDefaults
                ) {
                    Task {
                        if let result = await session.save(movieStore: movieStore, userStore: userStore),
                           session.isCurrent(movieStore: movieStore, userStore: userStore),
                           session.feedbackText == result.feedbackText {
                            let feedback = UINotificationFeedbackGenerator()
                            feedback.notificationOccurred(result.isLocallyAccepted ? .success : .warning)
                        }
                    }
                }
            } else {
                MovieRatingFlowUnavailableView(session: session)
            }
        }
        .task(id: currentContext) { await session.activate(movieStore: movieStore, userStore: userStore) }
        .onChange(of: movieStore.movies) { _, _ in refresh() }
        .onChange(of: movieStore.backlogMovies) { _, _ in refresh() }
        .onChange(of: userStore.users) { _, _ in refresh() }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in refresh() }
        .onChange(of: userStore.currentGroupId) { _, _ in refresh() }
        .onChange(of: session.shouldDismiss) { _, close in if close { dismiss() } }
        .onChange(of: scenePhase) { _, phase in if phase != .active { session.checkpoint() } }
        .onDisappear { session.checkpoint() }
    }

    private var currentContext: RatingDraftEditorContext? {
        session.context(movieStore: movieStore, userStore: userStore)
    }

    private func refresh() { session.refresh(movieStore: movieStore, userStore: userStore) }
}
