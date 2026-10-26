import Combine
import Foundation
internal import SwiftUI

/// Read navigation carries IDs and an original presentation lifetime, never a
/// copied store or a capability to mutate a movie or an event.
@MainActor
final class MovieNightFilmPollLinkRoute {
    enum Target { case event, suggestedMovie }
    let context: MovieRatingWriteContext
    let eventID: UUID
    let movieID: UUID?
    private let pollID: UUID
    private let identity: MovieNightPresentationIdentity
    private let nights: MovieNightStore
    private let movies: MovieStore
    private var retired = false
    private var observations: [AnyCancellable] = []

    init?(poll: MovieNightPoll, movies: MovieStore, users: UserStore,
          nights: MovieNightStore, target: Target) {
        guard let content = try? poll.filmContent(),
              movies.ratingWriteContext.groupId == poll.groupId else { return nil }
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        context = identity.context
        self.movies = movies
        self.nights = nights
        pollID = poll.id
        eventID = content.eventID
        let events = nights.events(for: poll.groupId).filter { $0.id == content.eventID }
        guard events.count == 1 else { return nil }
        switch target {
        case .event: movieID = nil
        case .suggestedMovie:
            guard let id = events.first?.suggestedMovie?.movieId else { return nil }
            movieID = id
        }
        guard isCurrent else { return nil }
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] values in
            guard let self else { return }
            let matches = (values[poll.groupId] ?? []).filter { $0.id == self.eventID }
            if matches.count != 1 || (self.movieID != nil && matches.first?.suggestedMovie?.movieId != self.movieID) {
                self.retired = true
            }
        })
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] values in
            guard let self else { return }
            if (values[poll.groupId] ?? []).filter({ $0.id == self.pollID }).count != 1 { self.retired = true }
        })
        observations.append(movies.$movies.dropFirst().sink { [weak self, weak movies] values in
            self?.checkMovie(in: values + (movies?.backlogMovies ?? []))
        })
        observations.append(movies.$backlogMovies.dropFirst().sink { [weak self, weak movies] values in
            self?.checkMovie(in: (movies?.movies ?? []) + values)
        })
    }

    var isCurrent: Bool {
        guard !retired, identity.isCurrent, let groupID = context.groupId else { return false }
        let polls = (nights.pollsByGroup[groupID] ?? []).filter { $0.id == pollID }
        guard polls.count == 1, let poll = polls.first,
              (try? poll.filmContent().eventID) == eventID else { return false }
        let targets = nights.events(for: groupID).filter { $0.id == eventID }
        guard targets.count == 1 else { return false }
        if let movieID {
            return targets.first?.suggestedMovie?.movieId == movieID && movieExists(movieID)
        }
        return true
    }

    private func movieExists(_ id: UUID) -> Bool {
        (movies.movies + movies.backlogMovies).filter {
            $0.id == id && (($0.groupId ?? "").isEmpty || $0.groupId == context.groupId)
        }.count == 1
    }

    private func checkMovie(in values: [Movie]) {
        if let movieID, values.filter({
            $0.id == movieID && (($0.groupId ?? "").isEmpty || $0.groupId == context.groupId)
        }).count != 1 { retired = true }
    }
}

nonisolated struct MovieNightFilmPollLinkAction: Sendable {
    let perform: @MainActor @Sendable (MovieNightFilmPollLinkRoute) -> Void
    @MainActor func callAsFunction(_ route: MovieNightFilmPollLinkRoute) { perform(route) }
}

private nonisolated struct MovieNightFilmPollLinkActionKey: EnvironmentKey {
    static let defaultValue = MovieNightFilmPollLinkAction(perform: { _ in })
}

extension EnvironmentValues {
    var movieNightFilmPollLinkAction: MovieNightFilmPollLinkAction {
        get { self[MovieNightFilmPollLinkActionKey.self] }
        set { self[MovieNightFilmPollLinkActionKey.self] = newValue }
    }
}
