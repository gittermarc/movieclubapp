internal import SwiftUI

/// The DatePicker's nonoptional fallback is confined to this uncommitted form.
struct MovieWatchedDateEditorView: View {
    @MovieDetailTheme private var theme
    let selection: MovieWatchedDateSelection
    @ObservedObject var editor: MovieDetailPersonalInfoEditor
    @EnvironmentObject private var movieStore: MovieStore
    @State private var selectedDate: Date

    init(selection: MovieWatchedDateSelection, editor: MovieDetailPersonalInfoEditor) {
        self.selection = selection
        self.editor = editor
        _selectedDate = State(initialValue: selection.proposedDate)
    }

    private var isCurrent: Bool {
        movieStore.ratingWriteContext == selection.target.context && editor.isCurrent(selection)
    }

    var body: some View {
        NavigationStack {
            Form {
                if isCurrent {
                    DatePicker("Gesehen am", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .listRowBackground(theme.listRow)
                        .accessibilityIdentifier("movie.detail.watched.editor.selection")
                    if let error = editor.dateError {
                        MovieDetailWarningLabel(message: error)
                            .listRowBackground(theme.listRow)
                    }
                } else {
                    Text("Der Film, die Gruppe oder das Datum wurde inzwischen geändert. Öffne die Datumsauswahl erneut.")
                        .foregroundStyle(theme.text)
                        .listRowBackground(theme.listRow)
                        .accessibilityIdentifier("movie.detail.watched.editor.unavailable")
                }
            }
            .modifier(MovieDetailForm())
            .navigationTitle(selection.originalDate == nil ? "Datum ergänzen" : "Datum ändern")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { editor.cancelDateSelection(selection.id) }
                        .accessibilityIdentifier("movie.detail.watched.editor.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { editor.confirmDateSelection(selection, date: selectedDate) }
                        .disabled(!isCurrent)
                        .accessibilityIdentifier("movie.detail.watched.editor.save")
                }
            }
        }
    }
}
