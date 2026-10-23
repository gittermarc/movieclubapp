import Foundation
import Combine

/// Revalidated at the detail action, actual sheet dismissal and shell handoff.
/// No profile is required here: the existing rating host owns member selection.
@MainActor
final class MovieNightRatingRoute {
    let request: MovieRatingFlowRequest
    private let identity: MovieNightPresentationIdentity
    private let movies: MovieStore
    private let nights: MovieNightStore
    private let completion: MovieNightCompletion
    private let permit: MovieNightCompletionPermit
    private let movieLease: MovieNightCompletionMovieLease
    private var observation: AnyCancellable?

    init?(event: MovieNightEvent, movies: MovieStore, users: UserStore, nights: MovieNightStore) {
        guard let completion = event.completion, let movieID = completion.actualMovie?.movieId,
              movies.ratingWriteContext.groupId == event.groupId,
              let source = try? movies.completionMovieSource(id: movieID, context: movies.ratingWriteContext),
              !source.isBacklog else { return nil }
        self.completion = completion
        self.movies = movies
        self.nights = nights
        let permit = MovieNightCompletionPermit()
        self.permit = permit
        let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        guard identity.isCurrent else { return nil }
        self.identity = identity
        request = MovieRatingFlowRequest(movieId: movieID, writeContext: identity.context, entry: .ownRating)
        movieLease = MovieNightCompletionMovieLease(movies: movies, movieID: movieID, permit: permit)
        observation = nights.$eventsByGroup.dropFirst().sink { groups in
            if groups[event.groupId]?.first(where: { $0.id == event.id }) != event { permit.invalidate() }
        }
    }

    var isCurrent: Bool {
        guard identity.isCurrent, permit.isValid,
              nights.events(for: completion.groupID).first(where: { $0.id == completion.eventID })?.completion == completion,
              let source = try? movies.completionMovieSource(id: request.movieId, context: request.writeContext)
        else { return false }
        return !source.isBacklog
    }
}
