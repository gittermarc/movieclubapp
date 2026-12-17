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
    private var subtitle: String? {
        state.kind == .personalizedRecommendations ? "Filmvorschläge von TMDb für euren Club" : shelf.subtitle
    }

    var body: some View {
        let statusText = Self.statusText(for: state)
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
                    Label(state.canRetry ? "Erneut versuchen" : "Aktualisieren", systemImage: "arrow.clockwise")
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
                .accessibilityLabel(state.canRetry ? "\(shelf.title) erneut laden" : "\(shelf.title) aktualisieren")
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
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .padding(.horizontal)
    }

    static func statusText(for state: MovieDiscoveryShelfState) -> String {
        let shelf = state.shelf
        switch state.phase {
        case .idle: return state.wasInterrupted ? "Laden unterbrochen" : "Noch nicht geladen"
        case .loading: return "Vorschläge werden geladen"
        case .refreshing:
            return shelf.isPartial ? "Teilergebnisse werden aktualisiert" : "Vorschläge werden aktualisiert"
        case .ready: return "\(shelf.results.count) Vorschläge"
        case .empty: return "Keine neuen Vorschläge"
        case .partial: return "Vorschläge nur teilweise geladen"
        case .failed:
            return shelf.hasVisibleContent
                ? "Aktualisierung fehlgeschlagen – bisherige Vorschläge bleiben verfügbar"
                : "Laden fehlgeschlagen"
        }
    }
}
