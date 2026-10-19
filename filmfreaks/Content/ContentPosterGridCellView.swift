//
//  ContentPosterGridCellView.swift
//  filmfreaks
//
//  Extracted from ContentView.swift
//

internal import SwiftUI

struct ContentPosterGridCellView: View {

    @EnvironmentObject private var displaySettings: DisplaySettings

    let movie: Movie
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            poster

            Text(movie.title)
                .font(.caption.weight(.semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            if displaySettings.showMovieYearInLists, !movie.year.isEmpty {
                Text(movie.year)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            ContentOwnRatingStatusView(status: ownRatingStatus, movieId: movie.id)

            ContentRatingValueView(movie: movie, compact: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var poster: some View {
        Rectangle()
            .fill(Color(.secondarySystemBackground))
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                if MovieMetadataPresentation.posterURL(path: movie.posterPath, width: .w500) != nil {
                    // The rectangle reserves natural 2:3 height. Measuring its
                    // overlay cannot collapse the grid cell or its text.
                    GeometryReader { geometry in
                        PreparedPosterImage(path: movie.posterPath, pointSize: geometry.size) { phase in
                            switch phase {
                            case .empty:
                                RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius, style: .continuous)
                                    .fill(Color.gray.opacity(0.15))
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .failure:
                                RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius, style: .continuous)
                                    .fill(Color.gray.opacity(0.15))
                                    .overlay {
                                        Image(systemName: "film")
                                            .foregroundStyle(.secondary)
                                    }
                            @unknown default:
                                RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius, style: .continuous)
                                    .fill(Color.gray.opacity(0.15))
                            }
                        }
                    }
                } else {
                    RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius, style: .continuous)
                        .fill(Color.gray.opacity(0.12))
                        .overlay {
                            Image(systemName: "film")
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius, style: .continuous))
            .shadow(color: Color.black.opacity(0.06), radius: 4, x: 0, y: 2)
            .accessibilityHidden(true)
    }
}
