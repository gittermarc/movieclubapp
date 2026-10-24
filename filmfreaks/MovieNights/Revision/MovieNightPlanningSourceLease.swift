import Combine
import Foundation

@MainActor
final class MovieNightPlanningSourceLease {
    private let permit: MovieNightCompletionPermit
    private let command: MovieNightPlanningCommand
    private let movies: MovieStore
    private var publishing = false
    private(set) var isRetired = false
    private var observations: [AnyCancellable] = []

    init(command: MovieNightPlanningCommand, movies: MovieStore, nights: MovieNightStore,
         permit: MovieNightCompletionPermit, accepted: Bool) throws {
        self.command = command
        self.movies = movies
        self.permit = permit
        guard !accepted else { return } // Repetition reads the durable receipt.
        guard matches(nights.eventsByGroup), sourceMatches(movies.backlogMovies) else { throw MovieNightPlanningError.conflict }
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            if !self.matches(groups) { self.retire() }
        })
        observations.append(movies.$backlogMovies.dropFirst().sink { [weak self] values in
            guard let self else { return }
            if !self.sourceMatches(values) { self.retire() }
        })
        observations.append(movies.$movies.dropFirst().sink { [weak self] values in
            guard let self, case .change(let change) = self.command,
                  case .set(let selected) = change.suggestedMovie,
                  selected != change.baseline.suggestedMovie else { return }
            if values.contains(where: { $0.id == selected.movieId }) { self.retire() }
        })
    }

    private func retire() { isRetired = true; permit.invalidate() }

    var isCurrent: Bool { !isRetired && sourceMatches(movies.backlogMovies) }

    func publish(_ body: () -> Void) {
        publishing = true
        defer { publishing = false }
        body()
    }

    private func matches(_ groups: [String: [MovieNightEvent]]) -> Bool {
        guard let event = groups[command.groupID]?.first(where: { $0.id == command.eventID }),
              event.completionPayload == nil else { return false }
        switch command {
        case .change(let change): return (try? MovieNightEventChange.matches(event, change.baseline)) == true
        case .answer(let answer): return event.status != .cancelled && (try? event.termIdentity()) == answer.term
        }
    }

    private func sourceMatches(_ backlog: [Movie]) -> Bool {
        guard case .change(let change) = command, case .set(let selected) = change.suggestedMovie,
              selected != change.baseline.suggestedMovie else { return true }
        let matches = backlog.filter { $0.id == selected.movieId }
        guard !movies.isRepairingMovieCache,
              (try? movies.requireReadableMovieCache(groupId: command.groupID)) != nil,
              !movies.movies.contains(where: { $0.id == selected.movieId }) else { return false }
        let eligible = MovieNightEditMovieCatalog.choices(backlog: backlog,
            watched: movies.movies, groupID: command.groupID)
        guard matches.count == 1, let movie = matches.first,
              eligible.contains(where: { $0.id == selected.movieId }),
              movies.ratingWriteContext.groupId == command.groupID else { return false }
        return MovieNightMovieRef(movie: movie) == selected
    }
}
