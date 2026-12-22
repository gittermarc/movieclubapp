internal import SwiftUI

struct MemberSelectionRow: View {
    let member: User
    let groupID: String?
    let selected: Bool
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            MemberAvatarView(member: member, groupId: groupID, size: 42, surfacePalette: theme.palette)
                .accessibilityHidden(true)
            Text(member.name)
                .font(.body.weight(selected ? .semibold : .regular))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
            if selected {
                if !size.isAccessibilitySize { Spacer(minLength: 0) }
                let pair = theme.palette?.selection
                HStack(spacing: 4) {
                    if pair != nil {
                        Image(systemName: "checkmark").accessibilityHidden(true)
                    }
                    Text("Aktiv")
                }
                .font(.caption)
                .foregroundStyle(pair?.foreground ?? .primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(4)
                .background(pair?.fill ?? Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                .layoutPriority(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}
