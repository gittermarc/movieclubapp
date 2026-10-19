internal import SwiftUI

struct StatsSectionHeaderView: View {
    let section: StatsPresentationSection
    let isExpanded: Bool
    let onToggle: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                Image(systemName: section.systemImage)
                    .font(.headline)
                    .foregroundStyle(displaySettings.tintColor)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Text(section.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(section.preview)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(displaySettings.metrics.cardPadding + 4)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(section.title)
        .accessibilityValue(isExpanded ? "Geöffnet" : "Geschlossen")
        .accessibilityHint(section.preview)
        .accessibilityIdentifier("stats.section.\(section.rawValue)")
    }
}
