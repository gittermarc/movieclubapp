internal import SwiftUI

struct GroupSettingsMemberAvatarStackView: View {
    @EnvironmentObject private var userStore: UserStore

    let members: [GroupSettingsActiveCardSnapshot.MemberPreview]
    let hiddenMemberCount: Int

    var body: some View {
        HStack(spacing: -9) {
            ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                GroupSettingsMemberAvatarView(
                    member: resolvedMember(for: member),
                    groupId: userStore.currentGroupId
                )
                    .zIndex(Double(members.count - index))
            }

            if hiddenMemberCount > 0 {
                GroupSettingsHiddenMembersBadge(count: hiddenMemberCount)
                    .zIndex(0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    var accessibilityLabel: String {
        let visibleNames = members.map(\.name)
        let visiblePart = visibleNames.joined(separator: ", ")

        if hiddenMemberCount > 0, !visiblePart.isEmpty {
            return "Mitglieder: \(visiblePart) und \(hiddenMemberCount) weitere"
        }
        if !visiblePart.isEmpty {
            return "Mitglieder: \(visiblePart)"
        }
        return "Keine Mitglieder"
    }

    private func resolvedMember(for preview: GroupSettingsActiveCardSnapshot.MemberPreview) -> User {
        userStore.users.first(where: { $0.id == preview.id })
            ?? User(id: preview.id, name: preview.name)
    }
}

private struct GroupSettingsMemberAvatarView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    let member: User
    let groupId: String?

    var body: some View {
        MemberAvatarView(
            member: member,
            groupId: groupId,
            size: 28,
            tintColor: displaySettings.tintColor,
            surfacePalette: theme.palette
        )
            .overlay(
                Circle()
                    .stroke(GroupCardColors(theme: theme, highlighted: true).surface, lineWidth: 2)
            )
            .accessibilityHidden(true)
    }
}

private struct GroupSettingsHiddenMembersBadge: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    let count: Int

    var body: some View {
        Text("+\(count)")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(accessibility.increasedContrast ? theme.text : (theme.palette?.accent ?? displaySettings.tintColor))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
            .frame(minHeight: 28)
            .background(
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .fill(theme.palette?.softAccent ?? Color(.tertiarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .stroke(GroupCardColors(theme: theme, highlighted: true).surface, lineWidth: 2)
            )
            .accessibilityHidden(true)
    }
}
