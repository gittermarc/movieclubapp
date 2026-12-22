internal import SwiftUI

struct TimelinePosterCardView: View {
    static let coordinateSpaceName = "timelineScroll"

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1
    @State private var width: CGFloat = 0
    @State private var measurement: TimelineInformationMeasurement?

    let movie: Movie
    let cardAspectRatio: CGFloat
    let parallaxStrength: CGFloat
    let parallaxClamp: CGFloat

    var body: some View {
        let presentation = TimelineCardPresentation(
            movie: movie, showRatings: displaySettings.showRatings,
            showTMDbRatingsInLists: displaySettings.showTMDbRatingsInLists,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            locale: locale, calendar: calendar, timeZone: timeZone
        )
        let mode = layoutMode(presentation: presentation)
        let posterSize = TimelineCardLayoutPolicy.posterSize(width: width, mode: mode, aspectRatio: cardAspectRatio)
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
        let layout = mode == .sideBySide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 0))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))

        layout {
            TimelinePosterViewport(
                path: movie.posterPath,
                motion: TimelinePosterMotion(reduceMotion: accessibility.reduceMotion, strength: parallaxStrength, clamp: parallaxClamp)
            )
            // Keep a real poster slot even before the first offered-width measurement.
            .aspectRatio(cardAspectRatio > 0 ? cardAspectRatio : 2.0 / 3.0, contentMode: .fit)
            .frame(width: width > 0 ? posterSize.width : nil, height: width > 0 ? posterSize.height : nil)
            .frame(maxWidth: mode == .stacked ? 360 : nil)
            .overlay(alignment: .bottomLeading) {
                if mode == .overlay {
                    TimelineCardInformationView(presentation: presentation, onPoster: true)
                        .background {
                            if accessibility.reduceTransparency || accessibility.increasedContrast {
                                Color.black
                            } else {
                                LinearGradient(
                                    colors: [.black.opacity(0.72), .black.opacity(0.94)],
                                    startPoint: .top, endPoint: .bottom
                                )
                            }
                        }
                }
            }
            .frame(maxWidth: mode == .sideBySide ? nil : .infinity)

            if mode != .overlay {
                TimelineCardInformationView(presentation: presentation, onPoster: false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TimelineCardInk(palette: theme.palette, onPoster: false).paper)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(MovieRatingCardStyle.border(tint: displaySettings.tintColor,
                                                          accessibility: accessibility, palette: theme.palette),
                               lineWidth: accessibility.increasedContrast ? 1.5 : 0.75)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 6)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .overlay(alignment: .topLeading) {
            // A hidden native measurement, independent of the chosen composition.
            // It has no image, actions, scroll coordinates or accessibility children.
            TimelineCardInformationView(presentation: presentation, onPoster: true)
                .frame(width: max(0, width))
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: TimelineInformationMeasurement.self) {
                    TimelineInformationMeasurement(width: $0.size.width, height: $0.size.height,
                                                   presentation: presentation, dynamicTypeSize: dynamicTypeSize,
                                                   fontDesign: displaySettings.fontDesign, density: displaySettings.uiDensity)
                } action: { measurement = $0 }
                .hidden()
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
    }

    private func layoutMode(presentation: TimelineCardPresentation) -> TimelineCardLayoutMode {
        let current = measurement.flatMap {
            $0.matches(width: width, presentation: presentation, dynamicTypeSize: dynamicTypeSize,
                       fontDesign: displaySettings.fontDesign, density: displaySettings.uiDensity) ? $0.height : nil
        }
        return TimelineCardLayoutPolicy.mode(
            width: width, informationHeight: current, posterAspectRatio: cardAspectRatio,
            textScale: textScale, largeText: dynamicTypeSize >= .xxLarge,
            accessibilityText: dynamicTypeSize.isAccessibilitySize,
            padding: displaySettings.metrics.cardPadding + 2, spacing: displaySettings.metrics.cardInnerSpacing
        )
    }
}

private nonisolated struct TimelineInformationMeasurement: Equatable {
    let width: CGFloat
    let height: CGFloat
    let presentation: TimelineCardPresentation
    let dynamicTypeSize: DynamicTypeSize
    let fontDesign: DisplaySettings.FontDesignPreference
    let density: DisplaySettings.UIDensity

    func matches(width: CGFloat, presentation: TimelineCardPresentation, dynamicTypeSize: DynamicTypeSize,
                 fontDesign: DisplaySettings.FontDesignPreference, density: DisplaySettings.UIDensity) -> Bool {
        abs(self.width - width) < 0.5 && self.presentation == presentation && self.dynamicTypeSize == dynamicTypeSize
            && self.fontDesign == fontDesign && self.density == density
    }
}
