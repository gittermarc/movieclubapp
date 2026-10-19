internal import SwiftUI

extension MovieSearchView {
    var viewState: MovieSearchViewState {
        MovieSearchViewState.resolve(
            query: query, recentQueries: viewModel.recentQueries,
            isLoading: viewModel.isLoading,
            hasResults: !resultsModel.sortedResults.isEmpty,
            isSearchFieldFocused: isSearchFieldFocused,
            shouldShowRecommendations: shouldShowRecommendations
        )
    }

    func accepts(_ context: MovieRatingWriteContext) -> Bool {
        viewModel.currentContext == context && collection.isCurrent(context)
    }

    func accepts(_ context: MovieSearchActionContext) -> Bool {
        accepts(context.writeContext) && collection.isCurrent(context)
    }

    func membershipState(for result: TMDbMovieResult) -> MovieSearchMembershipState {
        MovieSearchMembershipState(
            isInWatched: collection.watched.contains { MovieDiscoveryMembershipResolver.matches(result, movie: $0) },
            isInBacklog: collection.backlog.contains { MovieDiscoveryMembershipResolver.matches(result, movie: $0) }
        )
    }

    func handleRecentQueryTap(_ term: String) {
        query = term
        startSearch(reset: true)
    }

    func handleClearHistory() { viewModel.clearRecentQueries() }
    func handleDiscoveryRefresh(kind: MovieDiscoveryShelfKind? = nil) { requestDiscovery(force: true, kind: kind) }

    func openDetail(_ result: TMDbMovieResult, context: MovieSearchActionContext) {
        guard accepts(context) else { return }
        detailDestination = MovieSearchDetailDestination(result: result, context: context)
    }

    func handleAdd(_ result: TMDbMovieResult, to destination: MovieStoreAddDestination, context: MovieSearchActionContext) {
        guard accepts(context) else { return }
        guard let accepted = collection.add(
            MovieSearchMapper.convertToMovie(result), to: destination, actionContext: context
        ) else { return }
        synchronizeCollection()
        let text: String
        switch accepted.destination {
        case .watched:
            text = accepted.didInsert ? "Zu „Gesehen“ hinzugefügt" : "Bereits in „Gesehen“"
        case .backlog:
            text = accepted.didInsert ? "Zum Backlog hinzugefügt" : "Bereits im Backlog"
        }
        showConfirmation(text, context: context)
        requestDiscovery()
    }
}
