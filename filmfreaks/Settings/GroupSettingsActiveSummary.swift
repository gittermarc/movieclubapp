internal import SwiftUI

struct GroupSettingsMemberSummary: View {
    @MovieDetailTheme private var theme
    let snapshot: GroupSettingsActiveCardSnapshot
    let text: String
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        GroupSettingsAdaptiveRow(minimumTextWidth: 160, textIndex: 1) {
            GroupSettingsMemberAvatarStackView(members: snapshot.members, hiddenMemberCount: snapshot.hiddenMemberCount)
                .accessibilityIdentifier("groups.active.avatars")
            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(accessibility.increasedContrast ? theme.text : theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("groups.active.members")
        }
    }
}

struct GroupSettingsRecentActivity: View {
    @MovieDetailTheme private var theme
    let text: String
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        GroupSettingsAdaptiveRow(minimumTextWidth: 180, textIndex: 1) {
            Image(systemName: "clock")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .foregroundStyle(accessibility.increasedContrast ? theme.text : theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("groups.active.activity")
        }
    }
}
