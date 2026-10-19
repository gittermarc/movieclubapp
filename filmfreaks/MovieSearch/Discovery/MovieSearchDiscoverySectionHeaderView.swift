internal import SwiftUI

struct MovieSearchDiscoverySectionHeaderView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .subheadline) private var titleMinimum: CGFloat = 148
    @ScaledMetric(relativeTo: .caption2) private var statusGlyphSize: CGFloat = 16
    @MovieDetailAccessibility private var accessibility

    let state: MovieDiscoveryShelfState
    let onRefresh: (MovieDiscoveryShelfKind) -> Void

    private var shelf: MovieDiscoveryShelf { state.shelf }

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
                Button { onRefresh(state.kind) } label: {
                    Label(state.phase == .failed ? "Erneut versuchen" : "Aktualisieren", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                        .frame(minHeight: 44)
                        .background(Color(.secondarySystemBackground),
                            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
                }
                .buttonStyle(.plain)
                .disabled(state.isBusy)
                .foregroundStyle(accessibility.increasedContrast ? Color.primary : displaySettings.tintColor)
                .accessibilityLabel("\(shelf.title) aktualisieren")
                .accessibilityIdentifier("discover.shelf.\(shelf.kind.rawValue).refresh")
            }
            HStack(alignment: .top, spacing: 6) {
                Group {
                    if state.isBusy {
                        MovieSearchLoadingIndicator(title: statusText)
                            .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue).loading")
                    } else {
                        Color.clear
                    }
                }
                .frame(width: statusGlyphSize, height: statusGlyphSize)
                .accessibilityHidden(true)
                Text(statusText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue).state")
                    .accessibilityValue(state.phase.rawValue)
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
    private var statusText: String {
        switch state.phase {
        case .idle, .loading: return "Vorschläge werden geladen"
        case .refreshing: return "Vorschläge werden aktualisiert"
        case .ready: return "\(shelf.results.count) Vorschläge"
        case .empty: return "Keine neuen Vorschläge"
        case .failed: return state.value == nil ? "Laden fehlgeschlagen" : "Aktualisierung fehlgeschlagen – bisherige Vorschläge bleiben verfügbar"
        }
    }

}
