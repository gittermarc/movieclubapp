internal import SwiftUI

struct StatsSectionHeaderView: View {
    let section: StatsPresentationSection
    let isExpanded: Bool
    let onToggle: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    @MovieDetailTheme private var theme

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                Image(systemName: section.systemImage)
                    .font(.headline)
                    .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Text(section.title)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Text(section.preview)
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.metadata)
                    .accessibilityHidden(true)
            }
            .padding(displaySettings.metrics.cardPadding + 4)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(section.title)
        .accessibilityValue(isExpanded ? "Geöffnet" : "Geschlossen")
        .accessibilityHint(section.preview)
        .accessibilityIdentifier("stats.section.\(section.rawValue)")
    }
}
