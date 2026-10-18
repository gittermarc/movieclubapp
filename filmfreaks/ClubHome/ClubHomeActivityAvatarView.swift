internal import SwiftUI

struct ClubHomeActivityAvatarView: View {
    let presentation: ClubHomeActivityPresentation
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 34

    var body: some View {
        let member = presentation.member
        MemberAvatarView(member: member, fallbackName: member?.name ?? "",
            groupId: presentation.context.writeContext.groupId, size: size,
            tintColor: displaySettings.tintColor,
            requestIdentity: presentation.context.clubImageIdentity + "|activity-avatar|" + presentation.event.id)
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: presentation.symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(displaySettings.tintColor)
                    .padding(4)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
                    .overlay(Circle().stroke(Color.primary.opacity(0.08), lineWidth: 1))
                    .offset(x: 3, y: 3)
            }
            .accessibilityHidden(true)
    }
}
