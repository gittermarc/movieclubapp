import Combine
import Foundation

/// A live read boundary and synchronous mutation gate shared by all search details.
@MainActor
final class MovieSearchCollection: ObservableObject {
    @Published private(set) var revision = 0

    private let contextProvider: () -> MovieRatingWriteContext
    private let watchedProvider: () -> [Movie]
    private let backlogProvider: () -> [Movie]
    private let mutation: (Movie, MovieStoreAddDestination) -> MovieStoreAddResult?
    private var observation: AnyCancellable?
    let profileGuard = MovieSearchProfileGuard()
    let discoveryReader = MovieSearchDiscoveryReader()

    var currentContext: MovieRatingWriteContext { contextProvider() }
    var watched: [Movie] { watchedProvider() }
    var backlog: [Movie] { backlogProvider() }

    init(store: MovieStore, selectedUser: @escaping () -> User?, setsWatchedDateIfMissing: Bool = false) {
        contextProvider = { store.ratingWriteContext }
        watchedProvider = { store.movies }
        backlogProvider = { store.backlogMovies }
        mutation = { movie, destination in
            store.addMovie(
                movie, to: destination, selectedUser: selectedUser(),
                setsWatchedDateIfMissing: setsWatchedDateIfMissing
            )
        }
        // objectWillChange precedes the assignment. Notify readers on the next
        // actor turn; guards and computed reads always consult the store itself.
        observation = store.objectWillChange.sink { [weak self] _ in
            Task { @MainActor [weak self] in
                // A tracked change already has its own post-commit notification.
                guard let self, self.discoveryReader.posted == nil else { return }
                self.refresh()
            }
        }
    }

    init(
        context: MovieRatingWriteContext,
        watched: [Movie] = [],
        backlog: [Movie] = [],
        onAdd: @escaping (Movie, MovieStoreAddDestination) -> MovieStoreAddResult? = { _, _ in nil }
    ) {
        contextProvider = { context }
        watchedProvider = { watched }
        backlogProvider = { backlog }
        mutation = onAdd
    }

    func isCurrent(_ context: MovieRatingWriteContext) -> Bool {
        currentContext == context
    }

    func refresh() { revision &+= 1 }

    @discardableResult
    func add(
        _ movie: Movie,
        to destination: MovieStoreAddDestination,
        context: MovieRatingWriteContext
    ) -> MovieStoreAddResult? {
        guard isCurrent(context) else { return nil }
        let result = mutation(movie, destination)
        if result != nil { refresh() }
        return result
    }
}
