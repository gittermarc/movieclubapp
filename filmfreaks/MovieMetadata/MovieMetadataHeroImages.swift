internal import SwiftUI

struct MovieMetadataHeroPosterView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    let url: URL?

    var body: some View {
        Rectangle()
            .fill(theme.palette?.inset ?? Color(.secondarySystemBackground))
            .overlay {
                if let url {
                    CachedAsyncImage(url: url) { phase in
                        Color.clear.overlay {
                            switch phase {
                            case .empty:
                                ProgressView().tint(theme.metadata)
                            case .success(let image):
                                image.renderingMode(.original).resizable().scaledToFill()
                            case .failure:
                                fallback
                            @unknown default:
                                fallback
                            }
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
            .foregroundStyle(theme.metadata)
            .accessibilityLabel("Kein Poster verfügbar")
    }
}

struct MovieMetadataHeroBackgroundView: View {
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility
    let backdropURL: URL?
    let fallbackURL: URL?
    let reduceTransparency: Bool

    var body: some View {
        Rectangle()
            .fill(theme.palette?.inset ?? Color.black)
            .overlay {
                if let url = backdropURL ?? fallbackURL {
                    CachedAsyncImage(url: url) { phase in
                        // CachedAsyncImage attaches its task and cancellation to this view.
                        // Keep it mounted even before a backdrop exists or after a failure.
                        Color.clear.overlay {
                            if case .success(let image) = phase {
                                image.renderingMode(.original).resizable().scaledToFill()
                                    .blur(radius: backdropURL == nil ? 12 : 0)
                            }
                        }
                    }
                }
            }
            .overlay(theme.scrim(opaque: reduceTransparency, high: accessibility.increasedContrast))
            .clipped()
            .accessibilityHidden(true)
    }
}
