internal import SwiftUI

/// Compact when names fit; selection controls wrap instead of hiding member names.
struct ContentContextBar: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailAccessibility private var accessibility

    let groupName: String
    let totalMoviesInGroup: Int
    let tintColor: Color
    let activeMemberDisplayName: String
    let activeMemberInitials: String
    let hasActiveMemberSelected: Bool
    let activeMember: User?
    let activeMemberGroupId: String?
    let showsActivityButton: Bool
    let activityNewEventsCount: Int
    let onTapGroup: () -> Void
    let onTapActiveMember: () -> Void
    let onTapActivity: () -> Void

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                stackedContext
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: m.contextBarItemSpacing) {
                        groupButton
                        memberButton
                        if showsActivityButton { activityButton }
                    }
                    .fixedSize(horizontal: true, vertical: false)

                    stackedContext
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, m.contextBarHorizontalPadding)
        .padding(.vertical, 2)
        .background {
            let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
            if accessibility.reduceTransparency || accessibility.increasedContrast {
                shape.fill(Color(.secondarySystemGroupedBackground))
            } else {
                shape.fill(.thinMaterial)
            }
        }
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
                    .strokeBorder(Color.primary, lineWidth: 1.5)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }

    private var stackedContext: some View {
        VStack(alignment: .leading, spacing: 0) {
            groupButton
                .frame(maxWidth: .infinity, alignment: .leading)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: m.contextBarItemSpacing) {
                    memberButton
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 0)
                    if showsActivityButton { activityButton }
                }

                VStack(alignment: .leading, spacing: 0) {
                    memberButton
                    if showsActivityButton { activityButton }
                }
            }
        }
    }

    private var groupButton: some View {
        Button(action: onTapGroup) {
            HStack(spacing: 8) {
                Image(systemName: "person.3.sequence.fill")
                    .foregroundStyle(tintColor)
                    .accessibilityHidden(true)
                Text(groupName)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                selectionIndicator
            }
            .font(.subheadline)
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Aktuelle Gruppe: \(groupName)")
        .accessibilityHint("Gruppe auswählen")
        .accessibilityIdentifier("content.context.group")
    }

    private var memberButton: some View {
        Button(action: onTapActiveMember) {
            HStack(spacing: 8) {
                MemberAvatarView(
                    member: activeMember,
                    fallbackName: activeMemberInitials,
                    groupId: activeMemberGroupId,
                    size: 26,
                    tintColor: hasActiveMemberSelected ? tintColor : .secondary
                )
                .accessibilityHidden(true)
                Text(hasActiveMemberSelected ? activeMemberDisplayName : "Mitglied auswählen")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                selectionIndicator
            }
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hasActiveMemberSelected ? "Aktives Mitglied: \(activeMemberDisplayName)" : "Mitglied auswählen")
        .accessibilityHint("Aktives Mitglied auswählen")
        .accessibilityIdentifier("content.context.member")
    }

    private var activityButton: some View {
        GroupActivityStatusButton(
            tintColor: tintColor,
            newEventsCount: activityNewEventsCount,
            action: onTapActivity
        )
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityIdentifier("content.context.activity")
    }

    private var selectionIndicator: some View {
        Image(systemName: "chevron.down")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}
