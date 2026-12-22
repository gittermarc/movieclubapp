internal import SwiftUI

struct MovieSearchResultsContentView: View {
    @MovieSearchTheme private var theme

    let viewState: MovieSearchViewState
    let errorMessage: String?
    let results: [TMDbMovieResult]
    let canLoadMore: Bool
    let isLoadingMore: Bool
    let totalResults: Int
    @Binding var selectedSort: MovieSearchSortOption
    let keyboardHeight: CGFloat
    let keyboardAnimationDuration: Double

    @Binding var scrollPositionID: Int?

    let membershipState: (TMDbMovieResult) -> MovieSearchMembershipState
    let onLoadMore: () -> Void
    let onRetry: () -> Void
    let onOpenDetail: (TMDbMovieResult) -> Void
    let onAddToWatched: (TMDbMovieResult) -> Void
    let onAddToBacklog: (TMDbMovieResult) -> Void

    var body: some View {
        Group {
            switch viewState.primaryContent {
            case .loadingSkeleton:
                MovieSearchSkeletonResultsView(
                    keyboardHeight: keyboardHeight,
                    keyboardAnimationDuration: keyboardAnimationDuration
                )

            case .noResults:
                // A short landscape viewport must not push the pinned field
                // or club header up to satisfy the empty state's ideal height.
                ScrollView {
                    Group {
                        if let errorMessage {
                            MovieSearchFailureView(message: errorMessage, retry: onRetry)
                        } else {
                            Text("Keine Treffer. Bitte prüfe die Schreibweise.")
                                .foregroundStyle(theme.metadata)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, keyboardHeight > 0 ? 8 : 40)
                    .padding(.bottom, keyboardHeight)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .vertical)

            case .results:
                MovieSearchResultsListView(
                    results: results,
                    canLoadMore: canLoadMore,
                    isLoadingMore: isLoadingMore,
                    pageError: errorMessage,
                    totalResults: totalResults,
                    selectedSort: $selectedSort,
                    keyboardHeight: keyboardHeight,
                    keyboardAnimationDuration: keyboardAnimationDuration,
                    scrollPositionID: $scrollPositionID,
                    onLoadMore: onLoadMore,
                    rowContent: resultCard
                )

            case .idlePlaceholder, .none:
                EmptyView()
            }
        }
    }

    private func resultCard(for result: TMDbMovieResult) -> some View {
        let membership = membershipState(result)

        return MovieSearchResultCardView(
            result: result,
            isInWatched: membership.isInWatched,
            isInBacklog: membership.isInBacklog,
            onOpenDetail: {
                onOpenDetail(result)
            },
            onAddToWatched: {
                onAddToWatched(result)
            },
            onAddToBacklog: {
                onAddToBacklog(result)
            }
        )
    }
}
