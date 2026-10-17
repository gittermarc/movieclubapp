internal import SwiftUI

struct MovieMetadataHeroPosterView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    let url: URL?

    var body: some View {
        Rectangle()
            .fill(Color(.secondarySystemBackground))
            .overlay {
                if let url {
                    CachedAsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ProgressView().tint(.secondary)
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            fallback
                        @unknown default:
                            fallback
                        }
                    }
                } else {
                    fallback
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
    }

    private var fallback: some View {
        Image(systemName: "film")
            .font(.largeTitle)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Kein Poster verfügbar")
    }
}

struct MovieMetadataHeroBackgroundView: View {
    let backdropURL: URL?
    let fallbackURL: URL?
    let reduceTransparency: Bool

    var body: some View {
        Rectangle()
            .fill(Color.black)
            .overlay {
                if let url = backdropURL ?? fallbackURL {
                    CachedAsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                                .blur(radius: backdropURL == nil ? 12 : 0)
                        }
                    }
                }
            }
            // White text remains readable over even a completely white image.
            // Reduced transparency uses an opaque surface, without extra glass.
            .overlay(Color.black.opacity(reduceTransparency ? 1 : 0.76))
            .clipped()
            .accessibilityHidden(true)
    }
}
