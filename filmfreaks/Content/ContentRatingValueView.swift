internal import SwiftUI

extension ContentRatingValuePresentation {
    /// Keep spoken grid labels and the visible badge on the same display switches.
    @MainActor
    static func forLibrary(_ movie: Movie, display: DisplaySettings) -> Self? {
        make(movie: movie, ratingDisplayMode: display.ratingDisplayMode,
             showRatings: display.showRatings, showTMDbRatingsInLists: display.showTMDbRatingsInLists)
    }
}

/// Shared by card, compact row and grid; badge styling still follows DisplaySettings.
struct ContentRatingValueView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ContentLibraryTheme private var theme

    let movie: Movie
    var compact: Bool = false

    var body: some View {
        if let presentation = ContentRatingValuePresentation.forLibrary(movie, display: displaySettings) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    number(presentation)
                    source(presentation)
                }
                .fixedSize(horizontal: true, vertical: false)

                VStack(alignment: .leading, spacing: 2) {
                    number(presentation)
                    source(presentation)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(presentation.accessibilityLabel)
            .accessibilityIdentifier("content.ratingValue.\(movie.id.uuidString)")
        }
    }

    private func number(_ presentation: ContentRatingValuePresentation) -> some View {
        RatingBadgeView(
            value: presentation.value,
            font: compact ? .subheadline.weight(.semibold) : .headline,
            isCompactContext: compact,
            surfacePalette: theme.palette
        )
        .foregroundStyle(theme.text)
        .fixedSize()
    }

    private func source(_ presentation: ContentRatingValuePresentation) -> some View {
        Text(presentation.source.title)
            .font(.caption2)
            .foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)
    }
}
