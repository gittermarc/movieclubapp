internal import SwiftUI

/// Shared by card, compact row and grid; badge styling still follows DisplaySettings.
struct ContentRatingValueView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings

    let movie: Movie
    var compact: Bool = false

    private var presentation: ContentRatingValuePresentation? {
        ContentRatingValuePresentation.make(
            movie: movie,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            showRatings: displaySettings.showRatings,
            showTMDbRatingsInLists: displaySettings.showTMDbRatingsInLists
        )
    }

    var body: some View {
        if let presentation {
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
            isCompactContext: compact
        )
        .fixedSize()
    }

    private func source(_ presentation: ContentRatingValuePresentation) -> some View {
        Text(presentation.source.title)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
