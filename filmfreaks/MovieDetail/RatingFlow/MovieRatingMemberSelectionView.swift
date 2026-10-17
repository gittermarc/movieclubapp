internal import SwiftUI

/// The session owns validation and the required flush; the menu never changes
/// UserStore directly and never advertises members from another group.
struct MovieRatingMemberSelectionView: View {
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
                        MemberAvatarView(member: selectedMember, groupId: groupId, size: 34, tintColor: tintColor)
                        Text(selectedMember.name)
                            .accessibilityIdentifier("rating.member.current")
                    } else {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                        Text("Mitglied auswählen")
                    }
                    Spacer(minLength: 8)
                    if isSelecting {
                        ProgressView()
                            .accessibilityLabel("Entwurf wird vor dem Profilwechsel gesichert")
                            .accessibilityIdentifier("rating.member.progress")
                    } else {
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                    }
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .tint(tintColor)
            .disabled(members.isEmpty || onSelect == nil || isSelecting)
            .accessibilityLabel("Aktives Mitglied")
            .accessibilityValue(selectedMember?.name ?? "Kein Mitglied ausgewählt")
            .accessibilityHint("Mitglied derselben Gruppe auswählen.")
            .accessibilityIdentifier("rating.member.open")

            if members.isEmpty {
                Text("In dieser Gruppe ist noch kein Mitglied verfügbar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rating.member.error")
            }
        }
    }
}
