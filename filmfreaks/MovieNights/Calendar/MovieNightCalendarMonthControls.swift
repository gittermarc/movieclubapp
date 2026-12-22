internal import SwiftUI

struct MovieNightCalendarMonthControls: View {
    @MovieNightTheme private var theme
    let title: String
    let onPrevious: () -> Void
    let onNext: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        MovieNightAdaptiveRow(primaryMinimum: 150, spacing: displaySettings.metrics.rowHStackSpacing,
            forceVertical: textSize.isAccessibilitySize, direction: direction) {
            Text(title)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("movieNight.calendar.month")
            HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Vorheriger Monat")
                .accessibilityIdentifier("movieNight.calendar.previous")
                Button(action: onNext) {
                    Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Nächster Monat")
                .accessibilityIdentifier("movieNight.calendar.next")
            }
            .tint(theme.palette?.accent ?? displaySettings.tintColor)
            .foregroundStyle(theme.palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground))
        }
        .buttonStyle(.borderless)
    }
}
