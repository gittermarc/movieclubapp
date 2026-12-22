internal import SwiftUI

/// The session owns validation and the required flush; the menu never changes
/// UserStore directly and never advertises members from another group.
struct MovieRatingMemberSelectionView: View {
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance
    let members: [User]
    let selectedMember: User?
    let groupId: String?
    let tintColor: Color
    let isSelecting: Bool
    let errorMessage: String?
    let onSelect: ((UUID) async -> Bool)?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Menu {
                ForEach(members) { member in
                    Button {
                        Task { _ = await onSelect?(member.id) }
                    } label: {
                        if selectedMember?.id == member.id {
                            Label(member.name, systemImage: "checkmark")
                        } else {
                            Text(member.name)
                        }
                    }
                    .accessibilityIdentifier("rating.member.select.\(member.id.uuidString)")
                }
            } label: {
                HStack(spacing: 10) {
                    if let selectedMember {
                        MemberAvatarView(member: selectedMember, groupId: groupId, size: 34,
                                         tintColor: theme.palette?.accent ?? tintColor)
                            .accessibilityHidden(true)
                        Text(selectedMember.name)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("rating.member.current")
                    } else {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                        Text("Mitglied auswählen")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    if isSelecting {
                        ProgressView()
                            .tint(theme.palette?.accent ?? tintColor)
                            .accessibilityLabel("Entwurf wird vor dem Profilwechsel gesichert")
                            .accessibilityIdentifier("rating.member.progress")
                    } else {
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
                .padding(.horizontal, theme.palette == nil ? 0 : appearance?.settings.metrics.rowHStackSpacing ?? 12)
                .modifier(MovieRatingFieldSurface(field: .member))
                .contentShape(Rectangle())
            }
            .tint(theme.palette?.accent ?? tintColor)
            .disabled(members.isEmpty || onSelect == nil || isSelecting)
            .accessibilityLabel("Aktives Mitglied")
            .accessibilityValue(selectedMember?.name ?? "Kein Mitglied ausgewählt")
            .accessibilityHint("Mitglied derselben Gruppe auswählen.")
            .accessibilityIdentifier("rating.member.open")

            if members.isEmpty {
                Text("In dieser Gruppe ist noch kein Mitglied verfügbar.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let errorMessage {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if theme.palette != nil {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundStyle(.red).accessibilityHidden(true)
                    }
                    Text(errorMessage)
                        .foregroundStyle(theme.palette?.text ?? .red)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("rating.member.error")
                }
                .font(.caption)
            }
        }
    }
}
