internal import SwiftUI

/// The active card has a decorative mark and heading. Local and discovered
/// groups use the same name, detail and status layout with a subtitle.
struct GroupSettingsCardHeader: View {
    @MovieDetailTheme private var theme
    let name: String
    let subtitle: String?
    let detail: String
    let badge: String
    var groupID: String? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        GroupSettingsAdaptiveRow(minimumTextWidth: 220, textIndex: subtitle == nil ? 1 : 0) {
            if subtitle == nil {
                Image(systemName: "person.3.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                    .frame(width: 48, height: 48)
                    .background(theme.palette?.softAccent ?? displaySettings.tintColor.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                if subtitle == nil {
                    Text("Aktive Gruppe")
                        .font(.headline)
                        .accessibilityIdentifier("groups.active.title")
                }
                Text(name)
                    .font(subtitle == nil ? .title3.weight(.semibold) : .headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(identifier("name"))
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(detailColor)
                        .accessibilityHidden(subtitle == badge)
                        .accessibilityIdentifier(identifier("subtitle"))
                }
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(detailColor)
                    .accessibilityIdentifier(identifier("detail"))
            }
            .foregroundStyle(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            GroupSettingsBadgeView(text: badge)
                .accessibilityIdentifier(identifier("badge"))
        }
    }

    private var detailColor: Color {
        accessibility.increasedContrast ? theme.text : theme.metadata
    }

    private func identifier(_ part: String) -> String {
        if subtitle == nil { return "groups.active.\(part)" }
        return "groups.discovery.\(part).\(groupID ?? "local")"
    }
}

struct GroupSettingsBadgeView: View {
    @MovieDetailTheme private var theme
    let text: String
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
            .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
            .background(theme.palette?.softAccent ?? Color(.tertiarySystemBackground), in: shape)
            .overlay {
                shape.strokeBorder(MovieRatingCardStyle.border(tint: displaySettings.tintColor,
                    accessibility: accessibility, emphasized: true, palette: theme.palette),
                    lineWidth: accessibility.increasedContrast ? 1.5 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}
