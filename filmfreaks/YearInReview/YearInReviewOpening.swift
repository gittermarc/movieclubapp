import Foundation

/// Owned by the statistics path. Tab switches can unmount its destination
/// without removing the path, so the view's onDisappear cannot end this lease.
@MainActor
final class YearInReviewOpening {
    let id: UUID
    let context: MovieRatingWriteContext
    private(set) var model: YearInReviewModel?
    private var closed = false

    init(id: UUID, context: MovieRatingWriteContext) {
        self.id = id
        self.context = context
    }

    func start(
        movies: MovieStore, users: UserStore, clock: YearInReviewClock,
        work: YearInReviewWork = .local, imageClient: YearInReviewImageClient = .empty
    ) -> YearInReviewModel? {
        guard !closed, context == movies.ratingWriteContext else { return nil }
        if model == nil {
            model = YearInReviewModel(movies: movies, users: users, expected: context,
                                      clock: clock, work: work, imageClient: imageClient)
        }
        model?.start()
        return model
    }

    func close() {
        closed = true
        model?.close()
        model = nil
    }
}
