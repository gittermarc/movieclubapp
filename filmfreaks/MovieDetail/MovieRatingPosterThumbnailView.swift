//
//  MovieRatingPosterThumbnailView.swift
//  filmfreaks
//
//  Shared poster thumbnail for the ratings overview and review reader.
//

internal import SwiftUI

struct MovieRatingPosterThumbnailView: View {
    @MovieDetailTheme private var theme
    let movie: Movie
    let width: CGFloat
    let height: CGFloat
    let cornerRadius: CGFloat

    var body: some View {
        Group {
            if MovieMetadataPresentation.posterURL(path: movie.posterPath, width: .w500) != nil {
                PreparedPosterImage(path: movie.posterPath, pointSize: CGSize(width: width, height: height)) { phase in
                    switch phase {
                    case .empty:
                        placeholder(showsProgress: true)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        placeholder(showsProgress: false)
                    @unknown default:
                        placeholder(showsProgress: false)
                    }
                }
            } else {
                placeholder(showsProgress: false)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(theme.palette?.separator ?? Color.primary.opacity(0.08), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }

    private func placeholder(showsProgress: Bool) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(theme.palette?.inset ?? Color.gray.opacity(0.18))
            .overlay {
                if showsProgress {
                    ProgressView()
                } else {
                    Image(systemName: "film")
                        .font(.title2)
                        .foregroundStyle(theme.metadata)
                }
            }
    }
}
