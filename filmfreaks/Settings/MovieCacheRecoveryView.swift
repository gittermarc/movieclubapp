internal import SwiftUI

struct MovieCacheRecoveryView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var movieStore: MovieStore
    @State private var readTask: Task<Void, Never>?

    var body: some View {
        List {
            Section {
                SettingsValueRow(title: "Sammlung", value: movieStore.currentGroupName ?? "Lokale Sammlung")
                Text("Prüfe den vollständigen Bestand an Filmen und Bewertungen in iCloud. Der Abruf verändert deine Sammlung noch nicht.")
                    .foregroundStyle(theme.metadata)
            }
            .settingsRow()

            switch movieStore.movieCacheRecoveryState {
            case .idle:
                readSection
            case .loading:
                Section {
                    HStack {
                        ProgressView()
                        Text("Vollständiger Bestand wird gelesen …")
                            .foregroundStyle(theme.text)
                    }
                    Button("Abruf abbrechen", role: .cancel, action: cancel)
                }
                .settingsRow()
            case .ready(let preview):
                SettingsSection("In iCloud gefunden") {
                    SettingsValueRow(title: "Gesehen", value: String(preview.watchedCount))
                    SettingsValueRow(title: "Backlog", value: String(preview.backlogCount))
                    SettingsValueRow(title: "Bewertungen", value: String(preview.ratingCount))
                }
                Section {
                    if preview.watchedCount + preview.backlogCount == 0 {
                        Text("Das Ergebnis ist leer. Beim Übernehmen wird deine lokale Sammlung entsprechend ersetzt. Ausstehende lokale Änderungen bleiben erhalten.")
                            .foregroundStyle(theme.text)
                    } else {
                        Text("Beim Übernehmen wird die lokale Sammlung aus diesem Bestand neu aufgebaut. Ausstehende lokale Änderungen und Bewertungsentwürfe bleiben erhalten.")
                            .foregroundStyle(theme.text)
                    }
                    if preview.pendingMovieCount + preview.pendingRatingCount > 0 {
                        SettingsValueRow(title: "Ausstehende Filmänderungen", value: String(preview.pendingMovieCount))
                        SettingsValueRow(title: "Ausstehende Bewertungen", value: String(preview.pendingRatingCount))
                    }
                    Text("Der vorherige lokale Bestand wird vor der Übernahme gesichert.")
                        .foregroundStyle(theme.metadata)
                    Button("Bestand lokal übernehmen") { movieStore.applyMovieCacheRecovery() }
                        .accessibilityIdentifier("movie-cache-recovery-apply")
                    Button("Ergebnis verwerfen", role: .cancel, action: cancel)
                }
                .settingsRow()
            case .completed:
                Section {
                    Label("Sammlung wieder aufgebaut", systemImage: "checkmark.circle")
                        .foregroundStyle(theme.text)
                    Text("Der neue Bestand wurde lokal gespeichert. Eine Sicherung des vorherigen Bestands bleibt erhalten.")
                        .foregroundStyle(theme.metadata)
                }
                .settingsRow()
                readSection
            case .failed(let message):
                SettingsSection("Abruf oder Übernahme fehlgeschlagen") {
                    Text(message)
                        .foregroundStyle(theme.text)
                        .textSelection(.enabled)
                }
                readSection
            }
        }
        .settingsSurface()
        .navigationTitle("Sammlung wiederherstellen")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear(perform: cancel)
    }

    private var readSection: some View {
        Section {
            Button("Vollständigen iCloud-Bestand prüfen") {
                readTask = Task { await movieStore.prepareMovieCacheRecovery() }
            }
            .disabled(!movieStore.canRebuildMovieCache || movieStore.isRepairingMovieCache)
            .accessibilityIdentifier("movie-cache-recovery-read")
            Text("Nur noch in iCloud vorhandene Daten können wiederhergestellt werden.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
        .settingsRow()
    }

    private func cancel() {
        readTask?.cancel()
        readTask = nil
        movieStore.cancelMovieCacheRecovery()
    }
}
