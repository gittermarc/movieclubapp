internal import SwiftUI

struct TimelineCardInformationView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let presentation: TimelineCardPresentation
    let onPoster: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(presentation.title)
                .font(.headline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize {
                metadataColumn
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: displaySettings.metrics.chipContentSpacing) {
                        date
                        if let location = presentation.locationText { locationLabel(location) }
                    }
                    metadataColumn
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: displaySettings.metrics.chipContentSpacing) { yearAndRating }
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) { yearAndRating }
            }
        }
        .foregroundStyle(onPoster ? Color.white : Color.primary)
        .fontDesign(displaySettings.preferredFontDesign)
        .padding(displaySettings.metrics.cardPadding + 2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var metadataColumn: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            date
            if let location = presentation.locationText { locationLabel(location) }
        }
    }

    private var date: some View {
        Label(presentation.watchedDateText, systemImage: "calendar")
            .font(.caption)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func locationLabel(_ text: String) -> some View {
        Label(text, systemImage: "mappin.and.ellipse")
            .font(.caption)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var yearAndRating: some View {
        Text(presentation.year)
            .font(.caption)
            .fixedSize(horizontal: false, vertical: true)
        if let rating = presentation.ratingText {
            Label(rating, systemImage: "star.fill")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                .background(onPoster ? Color.white.opacity(0.16) : Color.primary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
