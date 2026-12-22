import Foundation
internal import SwiftUI

struct MovieSelectionFilterDialog: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieSelectionFilterSession
    @Environment(\.dismiss) private var dismiss
    @State private var usesExactDuration = false

    private var durationChoice: Binding<Int> {
        Binding(get: {
            guard let value = session.state.maximumRuntimeMinutes else { return 0 }
            return !usesExactDuration && [90, 120, 150].contains(value) ? value : -1
        }, set: { value in
            usesExactDuration = value == -1
            session.state.maximumRuntimeMinutes = value == 0 ? nil
                : (value == -1 ? session.state.maximumRuntimeMinutes ?? 120 : value)
        })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(MovieSelectionGenre.catalog) { genre in
                        Button {
                            if session.state.genreIDs.contains(genre.id) {
                                session.state.genreIDs.remove(genre.id)
                            } else { session.state.genreIDs.insert(genre.id) }
                        } label: {
                            HStack {
                                Text(genre.name).foregroundStyle(theme.text)
                                Spacer(minLength: 8)
                                Image(systemName: session.state.genreIDs.contains(genre.id)
                                      ? "checkmark.circle.fill" : "circle")
                                    .accessibilityHidden(true)
                            }.frame(minHeight: 44)
                        }
                        .accessibilityValue(session.state.genreIDs.contains(genre.id) ? "Ausgewählt" : "Nicht ausgewählt")
                        .accessibilityAddTraits(session.state.genreIDs.contains(genre.id) ? .isSelected : [])
                    }
                } header: {
                    Text("Genres")
                } footer: {
                    Text("Mehrere Genres: Eines davon genügt. Keine Auswahl schränkt das Genre nicht ein.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()
                Section {
                    Picker("Maximale Laufzeit", selection: durationChoice) {
                        Text("Unbegrenzt").tag(0)
                        Text("Bis 90 Minuten").tag(90)
                        Text("Bis 120 Minuten").tag(120)
                        Text("Bis 150 Minuten").tag(150)
                        Text("Genauer Wert").tag(-1)
                    }
                    if session.state.maximumRuntimeMinutes != nil {
                        Stepper(value: Binding(get: { session.state.maximumRuntimeMinutes ?? 120 },
                                               set: { session.state.maximumRuntimeMinutes = $0 }), in: 1...600) {
                            Text("Bis \(session.state.maximumRuntimeMinutes ?? 120) Minuten")
                        }
                        .accessibilityLabel("Maximale Laufzeit in Minuten")
                        .accessibilityValue("\(session.state.maximumRuntimeMinutes ?? 120)")
                    }
                } header: {
                    Text("Laufzeit")
                } footer: {
                    Text("Die Obergrenze zählt mit. Genre und Laufzeit müssen beide passen.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()
                MovieSelectionStreamingSection(session: session)
                Section {
                    Toggle("Ungeprüfte einbeziehen", isOn: $session.state.includeUnknown)
                } footer: {
                    Text("Standardmäßig sind nur bestätigte Treffer im Pool. Fehlende oder unbrauchbare Daten bleiben ungeprüft. Die Filterwahl liest zuerst lokale Daten. Nur die ausdrückliche Aktion Fehlende Daten prüfen lädt höchstens 20 Filme nach.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()
                Section {
                    Button("Filter zurücksetzen") { session.state = MovieSelectionFilterState() }
                        .frame(minHeight: 44)
                }
                .movieNightRow()
            }
            .movieNightList()
            .navigationTitle("Filme filtern")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }
}
