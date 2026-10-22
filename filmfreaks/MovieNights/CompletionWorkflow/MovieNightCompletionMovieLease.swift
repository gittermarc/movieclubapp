import Combine
import Foundation

/// Revokes the Event IO permit synchronously in Published.willSet when the
/// selected source is removed, moved or edited. Delete -> reinsert cannot revive
/// it, even if both changes happen before the suspended operation continues.
@MainActor
final class MovieNightCompletionMovieLease {
    private let movies: MovieStore
    private let movieID: UUID
    private let permit: MovieNightCompletionPermit
    private var fingerprint: String?
    private var isBacklog = false
    private var applyingTransfer = false
    private var observations: [AnyCancellable] = []

    init(movies: MovieStore, movieID: UUID, permit: MovieNightCompletionPermit) {
        self.movies = movies
        self.movieID = movieID
        self.permit = permit
        capture()
        observations.append(movies.$movies.dropFirst().sink { [weak self] watched in
            guard let self else { return }
            self.inspect(watched: watched, backlog: self.movies.backlogMovies)
        })
        observations.append(movies.$backlogMovies.dropFirst().sink { [weak self] backlog in
            guard let self else { return }
            self.inspect(watched: self.movies.movies, backlog: backlog)
        })
    }

    func performTransfer(_ operation: () throws -> Void) throws {
        applyingTransfer = true
        defer { applyingTransfer = false; capture() }
        try operation()
    }

    private func capture() {
        let watched = movies.movies.filter { $0.id == movieID }
        let backlog = movies.backlogMovies.filter { $0.id == movieID }
        guard watched.count + backlog.count == 1, let movie = (watched + backlog).first,
              let signature = try? MovieNightCompletionMoviePlan.fingerprint(movie) else {
            permit.invalidate()
            return
        }
        fingerprint = signature
        isBacklog = !backlog.isEmpty
    }

    private func inspect(watched: [Movie], backlog: [Movie]) {
        guard !applyingTransfer else { return }
        let sources = (isBacklog ? backlog : watched).filter { $0.id == movieID }
        let other = (isBacklog ? watched : backlog).contains { $0.id == movieID }
        guard !other, sources.count == 1, let movie = sources.first,
              (try? MovieNightCompletionMoviePlan.fingerprint(movie)) == fingerprint else {
            permit.invalidate()
            return
        }
    }
}
