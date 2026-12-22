internal import SwiftUI

/// Keep the final decision legible next to the button, including at the
/// largest text size where the earlier preview may be several screens away.
struct CollectionExportDisclosure: View {
    @MovieDetailTheme private var theme
    let preview: CollectionExportPreview

    var body: some View {
        CollectionExportPanel(title: "Vor der Übergabe") {
            Text("Vorgeschlagener Dateiname")
                .font(.subheadline)
                .foregroundStyle(theme.palette?.metadata ?? .primary)
            Text(verbatim: preview.transferFilename)
                .font(.body.weight(.medium))
                .collectionExportRole("export.share.filename")
            Text(verbatim: preview.movieScopeTitle + " · " + preview.ratingScopeTitle)
            if !preview.includedFields.isEmpty {
                Text(verbatim: preview.includedFields.joined(separator: ", "))
            }
            if preview.selection.ratings == .all {
                Text("Deine Auswahl umfasst auch vorhandene Beiträge anderer Mitglieder.")
            }
            Text(verbatim: preview.selection.backlogRatings
                ? "Verborgene Backlog-Bewertungen sind eingeschlossen."
                : "Keine Backlog-Bewertungen enthalten.")
                .collectionExportRole("export.share.backlog")
            Text("Mit „In Dateien sichern“ wählst du einen Ordner. Mit „Teilen“ übergibst du die Datei an ein anderes Ziel. Der Dateiname kann sich dabei ändern.")
            Text("Bereits übergebene Kopien können außerhalb der App bleiben. Du kannst sie hier nicht zurückholen.")
                .font(.body.weight(.semibold))
                .collectionExportRole("export.share.notice")
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct CollectionExportShareStatus: View {
    let outcome: CollectionExportShareOutcome
    @AccessibilityFocusState private var focused: Bool

    private var title: String {
        switch outcome {
        case .finished: return "Übergabe abgeschlossen."
        case .cancelled: return "Übergabe abgebrochen."
        case .failed: return "Übergabe fehlgeschlagen."
        }
    }

    var body: some View {
        Text(verbatim: title)
            .font(.headline)
            .fixedSize(horizontal: false, vertical: true)
            .collectionExportRole("export.share.status")
            .accessibilityFocused($focused)
            .onAppear { focused = true }
        if outcome != .finished {
            Text("Du kannst es mit derselben Datei erneut versuchen oder die Auswahl ändern.")
        }
    }
}
