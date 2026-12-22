internal import SwiftUI

/// Compact flexible names share one row whenever the actual width permits it.
struct ContentContextBar: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @MovieDetailAccessibility private var accessibility
    var reader = AppearancePaletteReader()
    @ScaledMetric(relativeTo: .subheadline) private var groupMinimum: CGFloat = 96
    @ScaledMetric(relativeTo: .subheadline) private var memberMinimum: CGFloat = 88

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
        let surface = reader.customPalette(for: displaySettings)?.shellSurface
        ContentContextLayout(
            groupMinimum: groupMinimum, memberMinimum: memberMinimum,
            spacing: max(4, m.contextBarItemSpacing - 4),
            usesAccessibilityText: dynamicTypeSize.isAccessibilitySize, layoutDirection: layoutDirection
        ) {
            groupButton(surface)
            memberButton(surface)
            if showsActivityButton { activityButton(surface) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, m.contextBarHorizontalPadding)
        .padding(.vertical, 2)
        .background {
            let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
            if let surface {
                shape.fill(surface.card)
            } else if accessibility.reduceTransparency || accessibility.increasedContrast {
                shape.fill(Color(.secondarySystemGroupedBackground))
            } else {
                shape.fill(.thinMaterial)
            }
        }
        .overlay {
            if accessibility.increasedContrast || surface?.style == .driveIn {
                let edge = accessibility.increasedContrast ? surface?.controlOutline : surface?.decorativeLine
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
                    .strokeBorder(edge ?? .primary, lineWidth: accessibility.increasedContrast ? 1.5 : 1)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }

    private func groupButton(_ surface: AppearancePalette?) -> some View {
        Button(action: onTapGroup) {
            HStack(spacing: 6) {
                Image(systemName: "person.3.sequence.fill")
                    .foregroundStyle(surface?.accent ?? tintColor)
                    .accessibilityHidden(true)
                Text(groupName)
                    .fontWeight(.semibold)
                    .foregroundStyle(surface.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .overlay(alignment: .trailing) {
                        // The existing six-point gap leaves room without moving the chevron.
                        if let surface, surface.style == .driveIn, !dynamicTypeSize.isAccessibilitySize {
                            Circle().fill(surface.ornament)
                                .frame(width: 3, height: 3)
                                .offset(x: layoutDirection == .leftToRight ? 4.5 : -4.5)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                selectionIndicator(surface)
            }
            .font(.subheadline)
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Aktuelle Gruppe: \(groupName)")
        .accessibilityHint("Gruppe auswählen")
        .accessibilityIdentifier("content.context.group")
    }

    private func memberButton(_ surface: AppearancePalette?) -> some View {
        Button(action: onTapActiveMember) {
            HStack(spacing: 6) {
                MemberAvatarView(
                    member: activeMember,
                    fallbackName: activeMemberInitials,
                    groupId: activeMemberGroupId,
                    size: 26,
                    tintColor: hasActiveMemberSelected ? tintColor : .secondary,
                    surfacePalette: surface
                )
                .accessibilityHidden(true)
                Text(hasActiveMemberSelected ? activeMemberDisplayName : "Mitglied auswählen")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(surface.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                selectionIndicator(surface)
            }
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hasActiveMemberSelected ? "Aktives Mitglied: \(activeMemberDisplayName)" : "Mitglied auswählen")
        .accessibilityHint("Aktives Mitglied auswählen")
        .accessibilityIdentifier("content.context.member")
    }

    private func activityButton(_ surface: AppearancePalette?) -> some View {
        GroupActivityStatusButton(
            tintColor: surface?.accent ?? tintColor,
            newEventsCount: activityNewEventsCount,
            usesCompactLabel: true,
            surfacePalette: surface,
            action: onTapActivity
        )
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityIdentifier("content.context.activity")
    }

    private func selectionIndicator(_ surface: AppearancePalette?) -> some View {
        Image(systemName: "chevron.down")
            .font(.caption2)
            .foregroundStyle(surface.map { AnyShapeStyle($0.metadata) } ?? AnyShapeStyle(.secondary))
            .accessibilityHidden(true)
    }
}
