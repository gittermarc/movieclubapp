internal import SwiftUI

extension MovieDetailView {
    var ratingEligibility: MovieRatingEligibility {
        movieStore.ratingEligibility(for: movie.id)
    }

    var ownRatingActionTitle: String {
        let current = movieStore.movies.first(where: { $0.id == movie.id })
            ?? movieStore.backlogMovies.first(where: { $0.id == movie.id })
        let contribution = OwnMovieRatingResolver.rating(
            in: current?.ratings ?? [], selectedUser: userStore.selectedUser,
            members: userStore.users,
            baselineRatingID: ratingDraftStatus.context == ratingDraftContext ? ratingDraftStatus.baselineRatingID : nil
        )
        return contribution == nil ? "Jetzt bewerten" : "Bewertung bearbeiten"
    }

    func openRatingFlow(entry: MovieRatingFlowRequest.Entry) {
        let request = MovieRatingFlowRequest(
            movieId: movie.id, writeContext: movieStore.ratingWriteContext, entry: entry
        )
        if let onRatingRequest {
            onRatingRequest(request)
        } else {
            ratingFlowRequest = request
        }
    }
}
