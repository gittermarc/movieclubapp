internal import SwiftUI
internal import UIKit

/// Stable sheet content, presented by detail or Content routing above list rows.
@MainActor
struct MovieRatingFlowHost: View {
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.appRatingHandoff) private var ratingHandoff
    @StateObject private var session: MovieRatingFlowSession
    @State private var isHandingOff = false
    @State private var isNavigationHeld = false
    private let uiDefaults: UserDefaults

    init(request: MovieRatingFlowRequest, draftStore: RatingDraftStore? = nil,
         uiDefaults: UserDefaults = DataSafetyRuntime.defaults,
         resumeAdmission: (@MainActor () -> Bool)? = nil) {
        _session = StateObject(wrappedValue: MovieRatingFlowSession(request: request, draftStore: draftStore,
            resumeAdmission: resumeAdmission))
        self.uiDefaults = uiDefaults
    }

    var body: some View {
        Group {
            if let movie = session.movie(in: movieStore) {
                MovieRatingsSheetView(
                    movie: .constant(movie), draftEditor: session.editor,
                    isEditorContextCurrent: session.editor.context == currentContext,
                    saveFeedbackText: session.feedbackText,
                    onClose: { await closeFromEditor() }, entry: session.request.entry,
                    onEdit: { session.setFeedback(nil) },
                    eligibleMembers: session.eligibleMembers(movieStore: movieStore, userStore: userStore),
                    onSelectMember: { id in
                        await session.selectMember(id: id, movieStore: movieStore, userStore: userStore)
                    },
                    isSelectingMember: session.isSelectingMember,
                    memberSelectionError: session.memberSelectionError,
                    isNavigationTransitioning: isHandingOff,
                    isNavigationHeld: isNavigationHeld,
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
                MovieRatingFlowUnavailableView(
                    session: session,
                    isNavigationTransitioning: isHandingOff,
                    isNavigationHeld: isNavigationHeld,
                    onClose: { await closeFromEditor() }
                )
            }
        }
        .onAppear { registerNavigationHandoff() }
        .task(id: currentContext) { await session.activate(movieStore: movieStore, userStore: userStore) }
        .onChange(of: movieStore.movies) { _, _ in refresh() }
        .onChange(of: movieStore.backlogMovies) { _, _ in refresh() }
        .onChange(of: userStore.users) { _, _ in refresh() }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in refresh() }
        .onChange(of: userStore.currentGroupId) { _, _ in refresh() }
        .onChange(of: session.shouldDismiss) { _, close in if close { dismiss() } }
        .onChange(of: scenePhase) { _, phase in if phase != .active { session.checkpoint() } }
        .onDisappear {
            session.checkpoint()
            ratingHandoff?.didDismiss(id: session.request.id)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let ratingHandoff {
                MovieRatingNavigationHandoffStatusView(
                    coordinator: ratingHandoff,
                    onTransitionEnded: { isHandingOff = false },
                    onPendingChanged: { isNavigationHeld = $0 }
                )
            }
        }
        .appShellUITestRatingControls()
        .clubRatingDraftUITestEditorControls()
    }

    private var currentContext: RatingDraftEditorContext? {
        session.context(movieStore: movieStore, userStore: userStore)
    }

    private func refresh() { session.refresh(movieStore: movieStore, userStore: userStore) }

    private func closeFromEditor() async -> Bool {
        if let ratingHandoff, ratingHandoff.hasPendingRequest {
            // A held route still owns the close contract, including its failure
            // state. Its retry performs the flush and final dismissal together.
            ratingHandoff.retry()
            return false
        }
        return await session.close()
    }

    private func registerNavigationHandoff() {
        guard let ratingHandoff else { return }
        let registered = ratingHandoff.register(
            id: session.request.id,
            close: {
                isHandingOff = true
                let secured = await session.checkpointForNavigation()
                if !secured { isHandingOff = false }
                return secured
            },
            dismiss: { dismiss() }
        )
        if !registered { dismiss() }
    }
}
