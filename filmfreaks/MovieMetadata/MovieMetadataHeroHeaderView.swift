internal import SwiftUI

/// A natural-height hero shared by collection and search details. Its backdrop is
/// decorative; text and poster sizing never depend on an image loading successfully.
struct MovieMetadataHeroHeaderView: View {
    @MovieDetailAccessibility private var accessibility
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let posterURL: URL?
    let backdropURL: URL?
    let posterFallbackBackgroundURL: URL?
    let title: String
    let yearText: String?
    let tmdbRating: Double?
    let groupRating: Double?
    let runtimeText: String?
    let certificationText: String?

    private var presentation: MovieMetadataHeroPresentation {
        MovieMetadataHeroPresentation(
            title: title,
            year: yearText,
            tmdbRating: tmdbRating,
            groupRating: groupRating,
            runtime: runtimeText,
            certification: certificationText
        )
    }

    var body: some View {
        MovieMetadataHeroLayout(
            spacing: displaySettings.metrics.rowHStackSpacing,
            forceVertical: dynamicTypeSize.isAccessibilitySize
        ) {
            MovieMetadataHeroPosterView(url: posterURL)
                .accessibilityHidden(true)

            identity
        }
        .padding(displaySettings.metrics.rowPadding + 4)
        .background {
            MovieMetadataHeroBackgroundView(
                backdropURL: backdropURL,
                fallbackURL: posterFallbackBackgroundURL,
                reduceTransparency: accessibility.reduceTransparency
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movie.metadata.hero")
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(presentation.title)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("movie.metadata.hero.title")

            if let year = presentation.year {
                Text(year)
                    .font(.subheadline)
                    .foregroundStyle(.white)
            }

            ForEach(presentation.ratings) { rating in
                Label(rating.text, systemImage: rating.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(rating.accessibilityText)
                    .accessibilityIdentifier("movie.metadata.hero.rating.\(rating.source)")
            }

            if !presentation.metadata.isEmpty {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 8) { metadataLabels }
                    VStack(alignment: .leading, spacing: 6) { metadataLabels }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var metadataLabels: some View {
        ForEach(presentation.metadata, id: \.self) { text in
            Text(text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.black.opacity(accessibility.reduceTransparency ? 1 : 0.36))
                .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        }
    }
}
