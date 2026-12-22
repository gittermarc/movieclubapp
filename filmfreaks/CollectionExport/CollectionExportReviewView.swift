import Foundation
internal import SwiftUI

/// The only input is the prepared review. No list, file or model access here.
struct CollectionExportReviewView: View {
    let preview: CollectionExportPreview
    let edit: () -> Void
    @AccessibilityFocusState private var fileFocused: Bool

    var body: some View {
        CollectionExportPanel(title: "Datei prüfen") {
            line("filename", preview.suggestedFilename)
                .font(.headline)
                .accessibilityFocused($fileFocused)
                .onAppear { fileFocused = true }
            line("format", preview.format.title)
            line("bytes", "\(preview.byteCount) Byte")
            line("version", "Schemaversion \(preview.schemaVersion)")
            line("time", "Erstellt \(preview.displayInstant)")
            line("zone", "Zeitzone der Sichtungen \(preview.timeZone)")
        }
        CollectionExportPanel(title: "Auswahl") {
            line("movies", preview.movieScopeTitle)
            line("scope", preview.selection.ratings == .all ? "Alle Clubbewertungen" : preview.ratingScopeTitle)
            line("fields", "Zusatzfelder \(preview.fieldList)")
        }
        counts
        CollectionExportPanel(title: "Hinweise zum Inhalt") {
            Text(verbatim: preview.localNotice)
                .collectionExportRole("export.preview.local")
            ForEach(preview.notices.indices, id: \.self) { index in
                Text(verbatim: preview.notices[index])
            }
            if preview.selection.ratings != .none && !preview.selection.comments {
                Text("Reine Textbewertungen zählen auch ohne Kommentartext als Beiträge.")
            }
            if preview.selection.ratings == .all {
                Text("Die Datei kann Bewertungen anderer Mitglieder enthalten, je nach Auswahl auch ihre Namen und vollständigen Kommentare.")
            }
            Text("Kommentare, Orte und Filmkombinationen können Personen erkennbar machen.")
        }
        .font(.callout)
        CollectionExportAction(title: "Auswahl ändern", id: "export.edit", perform: edit)
            .accessibilityHint("Verwirft die vorbereitete Datei und behält deine Auswahl.")
    }

    private var counts: some View {
        CollectionExportPanel(title: "In der Datei") {
            line("films", "Filme \(preview.filmCount)")
            line("watched", "Gesehen \(preview.watchedCount)")
            line("backlog", "Backlog \(preview.backlogCount)")
            CollectionExportDivider()
            line("rated", "Mit Beiträgen \(preview.filmsWithRatings)")
            line("unrated", "Ohne Beiträge \(preview.filmsWithoutRatings)")
            line("ratings", "Beiträge \(preview.ratingCount)")
            if let rows = preview.csvDataRows {
                CollectionExportDivider()
                line("rows", "Datenzeilen \(rows)")
                line("markers", "Markierte Textzellen \(preview.markedTextCells)")
                Text("Die Kopfzeile zählt separat. Bei mehreren Beiträgen wiederholen sich die Filmdaten.")
                    .font(.callout)
            }
        }
    }

    private func line(_ key: String, _ value: String) -> some View {
        Text(verbatim: value)
            .fixedSize(horizontal: false, vertical: true)
            .collectionExportRole("export.preview." + key)
    }
}

private nonisolated extension CollectionExportPreview {
    var fieldList: String { includedFields.isEmpty ? "Keine" : includedFields.joined(separator: ", ") }

    /// Show the exact UTC instant stored in v1, without consulting the device clock.
    var displayInstant: String {
        let parts = exportedAt.dropLast().split(separator: "T")
        guard parts.count == 2, exportedAt.last == "Z" else { return exportedAt }
        let date = parts[0].split(separator: "-").reversed().joined(separator: ".")
        return "\(date) · \(parts[1]) UTC"
    }
}
