import Combine
import Foundation

/// These publishers send in willSet. Never capture domain values inside their sinks.
@MainActor
final class YearInReviewObservation {
    private var subscriptions = Set<AnyCancellable>()
    let profile = MovieSearchProfileGuard()

    init(movies: MovieStore, users: UserStore, profileChanged: @escaping @MainActor () -> Void,
         invalidate: @escaping @MainActor () -> Void) {
        profile.observe(movies: movies, users: users, onChange: profileChanged)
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
