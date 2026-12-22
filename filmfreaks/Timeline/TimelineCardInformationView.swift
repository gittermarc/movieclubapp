internal import SwiftUI

/// Overlay and measured information share the same type and spacing. Only the
/// ink changes between the dark poster backing and the opaque information area.
struct TimelineCardInk {
    let paper: Color
    let title: Color
    let metadata: Color
    let rating: AppearanceColorPair

    init(palette: AppearancePalette?, onPoster: Bool) {
        let colors = palette?.shellSurface
        paper = colors?.card ?? Color(.secondarySystemBackground)
        if onPoster {
            title = .white
            metadata = .white
            rating = AppearanceColorPair(
                fill: colors == nil ? Color.white.opacity(0.16) : .black,
                foreground: .white
            )
        } else {
            title = colors?.text ?? .primary
            metadata = colors?.metadata ?? .primary
            rating = AppearanceColorPair(
                fill: colors?.softAccent ?? Color.primary.opacity(0.08),
                foreground: colors?.accent ?? .primary
            )
        }
    }
}

struct TimelineCardInformationView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailTheme private var theme

    let presentation: TimelineCardPresentation
    let onPoster: Bool

    private var ink: TimelineCardInk {
        TimelineCardInk(palette: theme.palette, onPoster: onPoster)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(presentation.title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(ink.title)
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
        .foregroundStyle(ink.metadata)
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
                .foregroundStyle(ink.rating.foreground)
                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
                .background(ink.rating.fill)
                .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
