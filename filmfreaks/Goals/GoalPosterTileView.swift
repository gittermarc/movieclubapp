//
//  GoalPosterTileView.swift
//  filmfreaks
//

internal import SwiftUI

/// Reusable poster tile used in Goals (e.g. 60x90 in cards, 40x60 in detail rows).
struct GoalPosterTileView: View {

    let posterURL: URL?
    var size: CGSize
    var cornerRadius: CGFloat
    // Movie-night and roulette tiles continue to use their existing fallback.
    private let palette: AppearancePalette?

    init(movie: Movie, size: CGSize = .init(width: 60, height: 90), cornerRadius: CGFloat = 10,
         palette: AppearancePalette? = nil) {
        self.palette = palette
        self.posterURL = movie.posterURL
        self.size = size
        self.cornerRadius = cornerRadius
    }

    init(posterURL: URL?, size: CGSize = .init(width: 60, height: 90), cornerRadius: CGFloat = 10) {
        self.palette = nil
        self.posterURL = posterURL
        self.size = size
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        Group {
            if let posterURL {
                PreparedPosterImage(url: posterURL, pointSize: size) { phase in
                    switch phase {
                    case .empty:
                        Rectangle().fill(palette?.inset ?? Color.gray.opacity(0.2))
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        fallback
                    @unknown default:
                        Rectangle().fill(palette?.inset ?? Color.gray.opacity(0.2))
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
        .accessibilityHidden(true)
    }

    private var fallback: some View {
        Rectangle()
            .fill(palette?.inset ?? Color.gray.opacity(0.15))
            .overlay {
                Image(systemName: "film")
                    .foregroundStyle(palette?.metadata ?? .secondary)
            }
    }
}
