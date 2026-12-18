internal import SwiftUI

/// One projection per detail host. Only the metadata coordinator owns the
/// full source page. Feedback changes never start or invalidate a load.
@MainActor
struct MovieDetailRecommendationFeed {
    let presentation: MovieRecommendationsPresentation?
    let isReady: Bool
    let onHide: (@MainActor (TMDbMovieResult) -> Void)?

    private let store: MovieFeedbackStore
    private let actions: MovieFeedbackActions
    private let context: MovieRatingWriteContext
    private let origin: MovieFeedbackActions.Origin
    private let isCurrent: @MainActor () -> Bool

    init(movieID: Int?, context: MovieRatingWriteContext,
         coordinator: MovieMetadataLoadCoordinator, store: MovieFeedbackStore,
         actions: MovieFeedbackActions, activation: UUID = UUID(),
         membership: @escaping @MainActor () -> (watched: [Movie], backlog: [Movie]),
         isCurrent: @escaping @MainActor () -> Bool) {
        self.store = store
        self.actions = actions
        self.context = context

        let visibility = store.visibility(for: context)
        isReady = visibility.isReady
        let source = coordinator.recommendationsSource
        let requestID = coordinator.fullLoadRequestID
        let origin = MovieFeedbackActions.Origin.detail(movieID, activation: activation,
                                                        request: requestID, source: source)
        self.origin = origin
        self.isCurrent = {
            isCurrent() && coordinator.fullLoadRequestID == requestID
                && coordinator.recommendationsSource == source
        }
        let project: @MainActor () -> MovieRecommendationsPresentation? = {
            guard visibility.isReady, isCurrent(), let movieID,
                  coordinator.details?.id == movieID, coordinator.fullLoadRequestID == requestID,
                  coordinator.recommendationsSource == source else { return nil }
            let lists = membership()
            return MovieRecommendationsPresentation.make(
                recommendations: coordinator.recommendations, source: source,
                currentTMDbId: movieID, watchedMovies: lists.watched,
                backlogMovies: lists.backlog, hiddenIDs: visibility.hiddenIDs
            )
        }
        let original = project()
        presentation = original
        guard visibility.canHide, let original else {
            onHide = nil
            return
        }
        onHide = { result in
            guard result.id > 0, original.items.contains(where: { $0.result == result }) else { return }
            // A revalidation can replace the source page while a menu is
            // open. Recheck the exact card and current membership on retry.
            actions.hide(result, in: store, visibility: visibility, origin: origin) {
                project()?.items.contains(where: { $0.result == result }) == true
            }
        }
    }

    /// Keep the return path mounted even if hiding the last card removed
    /// the entire horizontal section.
    @ViewBuilder
    var status: some View {
        if isCurrent() {
            MovieFeedbackStatusView(store: store, actions: actions,
                                    writeContext: context, origin: origin, isCurrent: isCurrent)
        }
    }
}
