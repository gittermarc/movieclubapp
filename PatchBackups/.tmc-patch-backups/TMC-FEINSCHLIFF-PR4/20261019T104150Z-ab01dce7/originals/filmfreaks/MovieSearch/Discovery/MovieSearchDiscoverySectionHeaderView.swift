internal import SwiftUI

struct MovieSearchDiscoverySectionHeaderView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .subheadline) private var titleMinimum: CGFloat = 148
    @MovieDetailAccessibility private var accessibility

    let shelf: MovieDiscoveryShelf
    let onRefresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            MovieSearchAdaptiveRow(primaryMinimum: titleMinimum,
                spacing: displaySettings.metrics.cardInnerSpacing,
                forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
                Label(shelf.title, systemImage: shelf.kind.symbolName)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Button(action: onRefresh) {
                    Label("Aktualisieren", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                        .frame(minHeight: 44)
                        .background(Color(.secondarySystemBackground),
                            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
                }
                .buttonStyle(.plain)
                .foregroundStyle(accessibility.increasedContrast ? Color.primary : displaySettings.tintColor)
                .accessibilityLabel("\(shelf.title) aktualisieren")
                .accessibilityIdentifier("discover.shelf.\(shelf.kind.rawValue).refresh")
            }
            if let subtitle = shelf.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .padding(.horizontal)
    }
}
