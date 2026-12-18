//
//  MovieSearchDiscoveryCardView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchDiscoveryCardView: View {
    let result: TMDbMovieResult
    let isInWatched: Bool
    let isInBacklog: Bool

    let onOpenDetail: () -> Void
    let onAddToWatched: () -> Void
    let onAddToBacklog: () -> Void
    var explanation: MovieSearchClubExplanation? = nil
    var onMoreLikeThis: (() -> Void)? = nil
    var onHide: (() -> Void)? = nil

    var body: some View {
        MovieSearchRecommendationCardView(
            result: result,
            isInWatched: isInWatched,
            isInBacklog: isInBacklog,
            onOpenDetail: onOpenDetail,
            onAddToWatched: onAddToWatched,
            onAddToBacklog: onAddToBacklog,
            explanation: explanation, onMoreLikeThis: onMoreLikeThis, onHide: onHide
        )
    }
}
