internal import SwiftUI

struct MovieSearchClubModeButton: View {
    let state: MovieDiscoveryShelfState
    let mode: MovieRecommendationMode
    let onToggle: (MovieRecommendationMode) -> Void

    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    private var active: Bool { mode == .explore }
    private var accent: Color { accessibility.increasedContrast ? .primary : display.tintColor }

    var body: some View {
        VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            Button { onToggle(mode) } label: {
                Label("Diesmal etwas anderes", systemImage: active ? "checkmark.circle.fill" : "shuffle")
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, display.metrics.chipHorizontalPadding)
                    .padding(.vertical, 6)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .background(active ? accent.opacity(0.13) : Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: display.pillCornerRadius))
                    .overlay {
                        RoundedRectangle(cornerRadius: display.pillCornerRadius)
                            .strokeBorder(active || accessibility.increasedContrast ? accent : display.tintStroke)
                            .allowsHitTesting(false)
                    }
            }
            .buttonStyle(.plain)
            .foregroundStyle(accent)
            .accessibilityValue(active ? "Ein" : "Aus")
            .accessibilityAddTraits(active ? .isSelected : [])
            .accessibilityHint(active ? "Stellt die normale Reihenfolge wieder her."
                                      : "Bevorzugt mehr Abwechslung bei Genres und Ausgangsfilmen.")
            .accessibilityIdentifier("discover.club.variety")
            .recommendationFootprint(.variety)
            if active, !state.isBusy, state.value?.exploration == nil {
                Text(state.shelf.hasVisibleContent
                     ? "Mit den aktuellen Vorschlägen ergibt sich dieselbe Reihenfolge."
                     : "Sobald Vorschläge vorliegen, berücksichtigen wir deine Wahl.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("discover.club.variety.message")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fontDesign(display.preferredFontDesign)
        .padding(.horizontal)
    }
}
