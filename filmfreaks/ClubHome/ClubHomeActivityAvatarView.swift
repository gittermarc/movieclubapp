internal import SwiftUI

struct ClubHomeActivityAvatarView: View {
    let presentation: ClubHomeActivityPresentation
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 34
    @ClubHomeTheme private var colors

    var body: some View {
        let member = presentation.member
        MemberAvatarView(member: member, fallbackName: member?.name ?? "",
            groupId: presentation.context.writeContext.groupId, size: size,
            tintColor: colors.accent,
            requestIdentity: presentation.context.clubImageIdentity + "|activity-avatar|" + presentation.event.id,
            surfacePalette: colors.palette)
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: presentation.symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(colors.accent)
                    .padding(4)
                    .background(colors.card, in: Circle())
                    .overlay(Circle().stroke(colors.palette?.controlOutline ?? Color.primary.opacity(0.08), lineWidth: 1))
                    .offset(x: 3, y: 3)
            }
            .accessibilityHidden(true)
    }
}
