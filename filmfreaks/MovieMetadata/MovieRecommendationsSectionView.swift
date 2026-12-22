//
//  MovieRecommendationsSectionView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieRecommendationsSectionView: View {
    @MovieDetailTheme private var theme
    let presentation: MovieRecommendationsPresentation
    let onOpenDetail: (TMDbMovieResult) -> Void
    let onAddToBacklog: (TMDbMovieResult) -> Void
    var onHide: (@MainActor (TMDbMovieResult) -> Void)? = nil

    private func hideAction(for item: MovieRecommendationPresentationItem) -> MovieRecommendationCardView.HideAction? {
        guard let onHide, item.id > 0, item.membershipState == .missing else { return nil }
        return .init(movieID: item.id) { onHide(item.result) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(presentation.title)
                    .font(.headline)

                if let subtitle = presentation.subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(presentation.items) { item in
                        MovieRecommendationCardView(
                            title: item.title,
                            yearText: item.yearText,
                            ratingText: item.ratingText,
                            posterURL: item.posterURL,
                            backdropURL: item.backdropURL,
                            membershipState: item.membershipState,
                            showsMembershipBadge: item.membershipState.isKnownListMember,
                            isCurrent: false,
                            onOpenDetail: {
                                onOpenDetail(item.result)
                            },
                            onAddToBacklog: {
                                onAddToBacklog(item.result)
                            },
                            hideAction: hideAction(for: item)
                        )
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieDetailSurface())
        .shadow(color: theme.palette == nil ? Color.black.opacity(0.03) : .clear, radius: 3, x: 0, y: 1)
    }
}
