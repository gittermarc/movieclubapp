internal import SwiftUI

struct MovieCacheRecoveryView: View {
    @EnvironmentObject private var movieStore: MovieStore
    @State private var readTask: Task<Void, Never>?

    var body: some View {
        List {
            Section {
                LabeledContent("Sammlung", value: movieStore.currentGroupName ?? "Lokale Sammlung")
                Text("Prüfe den vollständigen Bestand an Filmen und Bewertungen in iCloud. Der Abruf verändert deine Sammlung noch nicht.")
                    .foregroundStyle(.secondary)
            }

            switch movieStore.movieCacheRecoveryState {
            case .idle:
                readSection
            case .loading:
                Section {
                    HStack {
                        ProgressView()
                        Text("Vollständiger Bestand wird gelesen …")
                    }
                    Button("Abruf abbrechen", role: .cancel, action: cancel)
                }
            case .ready(let preview):
                Section("In iCloud gefunden") {
                    LabeledContent("Gesehen", value: String(preview.watchedCount))
                    LabeledContent("Backlog", value: String(preview.backlogCount))
                    LabeledContent("Bewertungen", value: String(preview.ratingCount))
                }
                Section {
                    if preview.watchedCount + preview.backlogCount == 0 {
                        Text("Das Ergebnis ist leer. Beim Übernehmen wird deine lokale Sammlung entsprechend ersetzt. Ausstehende lokale Änderungen bleiben erhalten.")
                    } else {
                        Text("Beim Übernehmen wird die lokale Sammlung aus diesem Bestand neu aufgebaut. Ausstehende lokale Änderungen und Bewertungsentwürfe bleiben erhalten.")
                    }
                    if preview.pendingMovieCount + preview.pendingRatingCount > 0 {
                        LabeledContent("Ausstehende Filmänderungen", value: String(preview.pendingMovieCount))
                        LabeledContent("Ausstehende Bewertungen", value: String(preview.pendingRatingCount))
                    }
                    Text("Der vorherige lokale Bestand wird vor der Übernahme gesichert.")
                        .foregroundStyle(.secondary)
                    Button("Bestand lokal übernehmen") { movieStore.applyMovieCacheRecovery() }
                        .accessibilityIdentifier("movie-cache-recovery-apply")
                    Button("Ergebnis verwerfen", role: .cancel, action: cancel)
                }
            case .completed:
                Section {
                    Label("Sammlung wieder aufgebaut", systemImage: "checkmark.circle")
                    Text("Der neue Bestand wurde lokal gespeichert. Eine Sicherung des vorherigen Bestands bleibt erhalten.")
                        .foregroundStyle(.secondary)
                }
                readSection
            case .failed(let message):
                Section("Abruf oder Übernahme fehlgeschlagen") {
                    Text(message)
                        .textSelection(.enabled)
                }
                readSection
            }
        }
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
                .foregroundStyle(.secondary)
        }
    }

    private func cancel() {
        readTask?.cancel()
        readTask = nil
        movieStore.cancelMovieCacheRecovery()
    }
}
