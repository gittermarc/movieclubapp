import Combine
import Foundation

/// These publishers send in willSet. Never capture domain values inside their sinks.
@MainActor
final class YearInReviewObservation {
    private var subscriptions = Set<AnyCancellable>()

    init(movies: MovieStore, users: UserStore, invalidate: @escaping @MainActor () -> Void) {
        @MainActor func watch<Value>(_ publisher: Published<Value>.Publisher) {
            publisher.dropFirst().sink { _ in invalidate() }.store(in: &subscriptions)
        }
        watch(movies.$movies)
        watch(movies.$backlogMovies)
        watch(movies.$currentGroupId)
        watch(movies.$ratingGroupActivationID)
        watch(movies.$isRepairingMovieCache)
        watch(users.$users)
        watch(users.$groupActivationID)
    }
}
