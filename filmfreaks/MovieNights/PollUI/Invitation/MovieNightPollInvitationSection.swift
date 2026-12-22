internal import SwiftUI

/// The host owns the editing gate so a window handoff cannot discard staged text.
struct MovieNightPollInvitationSection: View {
    let input: MovieNightPollInvitationInput
    let suggestion: String?
    let canEdit: Bool
    @Binding var isEditing: Bool
    let onApply: (MovieNightPollInvitationInput) -> Bool
    var originalNote: String? = nil
    @State private var addingNote = false
    @MovieNightTheme private var theme
    @EnvironmentObject private var display: DisplaySettings

    var body: some View {
        let value = input.effective(suggestion: suggestion, originalNote: originalNote)
        let showNote = addingNote || !input.note.isEmpty
        VStack(alignment: .leading, spacing: 10) {
            if canEdit {
                Button {
                    addingNote = false
                    isEditing = true
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        heading(value.title)
                        Label("Bearbeiten", systemImage: "pencil").font(.callout.weight(.semibold))
                            .foregroundStyle(theme.accent).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(value.title), Einladung bearbeiten")
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("movieNight.poll.invitation.edit")
            } else {
                heading(value.title).accessibilityAddTraits(.isHeader)
            }
            if let note = value.note, !note.isEmpty {
                Text(note).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.poll.invitation.previewNote")
            } else if canEdit {
                Button {
                    addingNote = true
                    isEditing = true
                } label: {
                    Label("Notiz hinzufügen", systemImage: "plus").frame(minHeight: 44)
                }
                .movieNightChoiceButton(false, standardTint: display.tintColor)
                .accessibilityIdentifier("movieNight.poll.invitation.addNote")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).movieNightInsetSurface()
        .sheet(isPresented: $isEditing) {
            MovieNightPollInvitationEditor(input: input, suggestion: suggestion,
                showNote: showNote, canEdit: canEdit, originalNote: originalNote,
                onCancel: { isEditing = false }, onApply: { proposed in
                    guard onApply(proposed) else { return false }
                    isEditing = false
                    return true
                })
                .presentationCompactAdaptation(.sheet)
                .interactiveDismissDisabled()
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.title2.bold()).foregroundStyle(theme.text)
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
    }
}
