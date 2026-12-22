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
    @Environment(\.movieRatingContinuation) private var continuation
    @StateObject private var session: MovieRatingFlowSession
    @State private var isHandingOff = false
    @State private var isNavigationHeld = false
    private let uiDefaults: UserDefaults

    init(request: MovieRatingFlowRequest, draftStore: RatingDraftStore? = nil,
         uiDefaults: UserDefaults = DataSafetyRuntime.defaults,
         resumeAdmission: (@MainActor () -> Bool)? = nil,
         continuationAdmission: (@MainActor () -> Bool)? = nil) {
        _session = StateObject(wrappedValue: MovieRatingFlowSession(request: request, draftStore: draftStore,
            resumeAdmission: resumeAdmission, continuationAdmission: continuationAdmission))
        self.uiDefaults = uiDefaults
    }

    var body: some View {
        // The continuation model can publish before the editor finishes cleanup.
        // Pass the session's later feedback directly into both sheet variants.
        let feedback = session.feedbackText
        Group {
            if let continuation {
                MovieRatingContinuationScope(model: continuation.model, request: session.request) { presentation in
                    ratingContent(feedback: feedback, presentation: presentation, onContinue: {
                        Task {
                            await continuation.model.saveAndContinue(session: session,
                                openNext: continuation.openNext, feedback: notifySaveFeedback)
                        }
                    })
                }
            } else {
                ratingContent(feedback: feedback, presentation: nil, onContinue: nil)
            }
        }
        .onAppear {
            registerNavigationHandoff()
            continuation?.model.hostDidAppear(session.request)
        }
        .task(id: currentContext) { await session.activate(movieStore: movieStore, userStore: userStore) }
        .onChange(of: movieStore.movies) { _, _ in refresh() }
        .onChange(of: movieStore.backlogMovies) { _, _ in refresh() }
        .onChange(of: userStore.users) { _, _ in refresh() }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in refresh() }
        .onChange(of: userStore.currentGroupId) { _, _ in refresh() }
        .onChange(of: session.shouldDismiss) { _, close in if close { dismiss() } }
        .onChange(of: scenePhase) { _, phase in if phase != .active { session.checkpoint() } }
        .onDisappear {
            session.didDisappear()
            session.checkpoint()
            continuation?.model.hostDidDisappear(session.request)
            // The sheet owner acknowledges actual dismissal in its onDismiss.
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
        .appShellUITestRatingControls(request: session.request)
        .clubRatingDraftUITestEditorControls(session: session)
    }

    @ViewBuilder
    private func ratingContent(feedback: String?, presentation: MovieRatingContinuationPresentation?,
                               onContinue: (() -> Void)?) -> some View {
            if let movie = session.movie(in: movieStore) {
                MovieRatingsSheetView(
                    movie: .constant(movie), draftEditor: session.editor,
                    isEditorContextCurrent: session.editor.context == currentContext,
                    saveFeedbackText: feedback,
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
                    uiDefaults: uiDefaults,
                    continuation: presentation, onSaveAndContinue: onContinue
                ) {
                    Task {
                        if let result = await session.save(movieStore: movieStore, userStore: userStore),
                           session.isCurrent(movieStore: movieStore, userStore: userStore),
                           session.feedbackText == result.feedbackText {
                            notifySaveFeedback(result)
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
                .modifier(MovieDetailAppearance())
            }
    }

    private var currentContext: RatingDraftEditorContext? {
        session.context(movieStore: movieStore, userStore: userStore)
    }

    private func notifySaveFeedback(_ result: MovieRatingSaveResult) {
        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(result.isLocallyAccepted ? .success : .warning)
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
