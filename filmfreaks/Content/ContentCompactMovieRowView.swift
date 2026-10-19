//
//  ContentCompactMovieRowView.swift
//  filmfreaks
//
//  Extracted from ContentView.swift
//

internal import SwiftUI

struct ContentCompactMovieRowView: View {

    @EnvironmentObject private var displaySettings: DisplaySettings

    let movie: Movie
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        let row = HStack(spacing: m.compactRowHStackSpacing) {
            if displaySettings.showPosterInCompactList {
                if MovieMetadataPresentation.posterURL(path: movie.posterPath, width: .w500) != nil {
                    PreparedPosterImage(path: movie.posterPath, pointSize: CGSize(width: 34, height: 50)) { phase in
                        switch phase {
                        case .empty:
                            Rectangle()
                                .foregroundStyle(.gray.opacity(0.2))
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Rectangle()
                                .foregroundStyle(.gray.opacity(0.2))
                                .overlay {
                                    Image(systemName: "film")
                                }
                        @unknown default:
                            Rectangle()
                                .foregroundStyle(.gray.opacity(0.2))
                        }
                    }
                    .frame(width: 34, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
                } else {
                    Rectangle()
                        .foregroundStyle(.gray.opacity(0.12))
                        .frame(width: 34, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
                        .overlay {
                            Image(systemName: "film")
                                .foregroundStyle(.secondary)
                        }
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(movie.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)

                ContentOwnRatingStatusView(status: ownRatingStatus, movieId: movie.id)

                ContentRatingValueView(movie: movie, compact: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        if displaySettings.cardStyle == .cards {
            row
                .padding(.vertical, m.compactRowVerticalPadding)
                .padding(.horizontal, m.rowPadding)
                .background(
                    RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                        .fill(Color(.secondarySystemBackground))
                )
                .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
                .padding(.vertical, m.cardVerticalSpacing)
        } else {
            row
                .padding(.vertical, m.compactRowVerticalPadding)
        }
    }
}
