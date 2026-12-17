import Combine
import Foundation

/// Retire the old generation synchronously in willSet. Capture only after
/// the publishing actor turn, including dependent changes from didSet.
@MainActor
final class MovieSearchDiscoveryReader {
    private weak var movies: MovieStore?
    private weak var users: UserStore?
    private var observations = Set<AnyCancellable>()
    private(set) var posted: Task<Void, Never>?
    private(set) var requiresActiveStores = false
    private(set) var movieVersion = UUID()
    private(set) var memberVersion = UUID()

    func observe(movies: MovieStore, users: UserStore, changed: @escaping @MainActor () -> Void) {
        self.movies = movies
        self.users = users
        requiresActiveStores = true
        @MainActor func watch<Value>(_ publisher: Published<Value>.Publisher, membership: Bool = false) {
            publisher.dropFirst().sink { [weak self] _ in
                guard let self else { return }
                if membership { self.memberVersion = UUID() }
                else { self.movieVersion = UUID() }
                guard self.posted == nil else { return }
                self.posted = Task { @MainActor [weak self] in
                    self?.posted = nil
                    changed()
                }
            }.store(in: &observations)
        }
        watch(movies.$movies)
        watch(movies.$backlogMovies)
        watch(movies.$currentGroupId)
        watch(movies.$ratingGroupActivationID)
        watch(movies.$isRepairingMovieCache)
        watch(users.$users, membership: true)
        watch(users.$groupActivationID, membership: true)
    }

    func capture(context: MovieRatingWriteContext) -> MovieTasteSource? {
        guard posted == nil, let movies, let users else { return nil }
        return MovieTasteSource.capture(movies: movies, users: users, expected: context,
                                        memberActivationID: users.groupActivationID)
    }
}
