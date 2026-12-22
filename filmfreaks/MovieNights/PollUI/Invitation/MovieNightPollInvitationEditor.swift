internal import SwiftUI

/// A sheet-local copy makes cancellation independent of the host draft.
struct MovieNightPollInvitationEditor: View {
    private enum Field: Hashable { case title, note }
    @FocusState private var focus: Field?
    @State private var input: MovieNightPollInvitationInput
    @State private var showNote: Bool
    @State private var rejected = false
    @EnvironmentObject private var display: DisplaySettings
    @MovieNightTheme private var theme
    let suggestion: String?
    let canEdit: Bool
    let originalNote: String?
    let onCancel: () -> Void
    let onApply: (MovieNightPollInvitationInput) -> Bool

    init(input: MovieNightPollInvitationInput, suggestion: String?, showNote: Bool, canEdit: Bool,
         originalNote: String? = nil, onCancel: @escaping () -> Void, onApply: @escaping (MovieNightPollInvitationInput) -> Bool) {
        _input = State(initialValue: input)
        _showNote = State(initialValue: showNote)
        self.suggestion = suggestion
        self.canEdit = canEdit
        self.originalNote = originalNote
        self.onCancel = onCancel
        self.onApply = onApply
    }

    var body: some View {
        let value = input.effective(suggestion: suggestion, originalNote: originalNote)
        let issue = value.issue
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    fields(value)
                    if let issue {
                        Text(issue).font(.callout).accessibilityIdentifier("movieNight.poll.invitation.issue")
                    }
                    if !canEdit || rejected {
                        Text("Die Einladung kann gerade nicht übernommen werden. Prüfe Gruppe, Profil und Schreibzugang.")
                            .font(.callout)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(16).appSectionReadableWidth(maximum: 680)
            }
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("movieNight.poll.invitation.editor")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    guard canEdit, input.effective(suggestion: suggestion, originalNote: originalNote).issue == nil else { return }
                    if !onApply(input) { rejected = true }
                } label: {
                    Text("Übernehmen").font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                }
                .appearancePrimaryAction(display).disabled(!canEdit || issue != nil)
                .accessibilityIdentifier("movieNight.poll.invitation.apply")
                .padding(.horizontal, 16).padding(.vertical, 8)
                .appSectionReadableWidth(maximum: 680).movieNightBarSurface()
            }
            .movieNightPage(display)
            .navigationTitle("Deine Einladung").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen", action: onCancel)
                        .accessibilityIdentifier("movieNight.poll.invitation.cancel")
                }
            }
        }
        .fontDesign(display.preferredFontDesign)
    }

    @ViewBuilder private func fields(_ value: MovieNightPollInvitation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            field(.title, label: "Titel", text: Binding(get: { input.title ?? suggestion ?? "" },
                set: { input.title = $0 }))
            count(value.title.count, limit: MovieNightPollLimits.maximumTitleCharacters, field: "title")
            if let suggestion, input.title != nil {
                Button { input.title = nil } label: {
                    Label("Vorschlag verwenden", systemImage: "arrow.uturn.backward")
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .movieNightChoiceButton(false, standardTint: display.tintColor)
                .accessibilityHint(suggestion)
                .accessibilityIdentifier("movieNight.poll.invitation.reset")
            }
        }
        if showNote {
            VStack(alignment: .leading, spacing: 8) {
                field(.note, label: "Notiz für die Runde", text: $input.note)
                count(input.note.count, limit: MovieNightPollLimits.maximumNoteCharacters, field: "note")
            }
        } else {
            Button { showNote = true } label: {
                Label("Notiz hinzufügen", systemImage: "plus").frame(minHeight: 44)
            }
            .movieNightChoiceButton(false, standardTint: display.tintColor)
            .accessibilityIdentifier("movieNight.poll.invitation.addNote")
        }
    }

    private func field(_ field: Field, label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.headline).accessibilityHidden(true)
            TextField(label, text: text, axis: .vertical)
                .movieNightField().frame(minHeight: 44)
                .focused($focus, equals: field)
                .overlay {
                    if focus == field {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(theme.accent, lineWidth: theme.highContrast ? 3 : 2)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(label)
                .accessibilityIdentifier("movieNight.poll.invitation." + (field == .title ? "title" : "note"))
        }
    }

    @ViewBuilder private func count(_ count: Int, limit: Int, field: String) -> some View {
        if MovieNightPollInvitation.showsCount(count, limit: limit) {
            Text("\(count) von \(limit) Zeichen").font(.caption).foregroundStyle(theme.metadata)
                .accessibilityIdentifier("movieNight.poll.invitation.\(field)Count")
        }
    }
}
