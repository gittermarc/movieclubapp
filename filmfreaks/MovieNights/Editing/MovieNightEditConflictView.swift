import Foundation
internal import SwiftUI

struct MovieNightEditConflictView: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightEditFormModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Aktuellen Stand prüfen").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Deine Eingaben sind erhalten. Vergleiche sie mit dem aktuellen Stand aus dem Store, bevor du erneut speicherst.")
            if let current = model.latest {
                Text(current.proposedStart, format: .dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
                Text("Film: \(current.suggestedMovie?.title ?? "Kein Film")")
                Text("Notiz: \(current.note ?? "Keine Notiz")")
                Text("Status: \(current.phaseTitle)").font(.callout).foregroundStyle(theme.metadata)
            } else { Text("Der Filmabend ist nicht mehr vorhanden.") }
            if let issue = model.currentIssue { Text(issue).font(.callout) }
            Button("Diesen Stand als Ausgangslage übernehmen") { model.reviewLatest() }
                .appearanceSecondaryAction()
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
                .disabled(!model.canReview)
                .accessibilityIdentifier("movieNight.edit.review")
            Text("Nur deine ausdrücklich geänderten Felder werden danach erneut angeboten. Speichern bleibt ein eigener Schritt.")
                .font(.callout).foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("movieNight.edit.conflict")
    }
}
