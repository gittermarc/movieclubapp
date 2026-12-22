import Foundation
internal import SwiftUI

struct MovieNightEditSummaryView: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightEditFormModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let change = try? model.draft.change(from: model.baseline, operationID: model.id, at: model.baseline.updatedAt) {
                if change.proposedStart != nil {
                    Text("Neuer Termin").font(.subheadline.weight(.semibold))
                    Text(model.draft.start, format: .dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
                        .accessibilityLabel(Text("Geänderter Termin: \(model.draft.start, format: .dateTime.day().month(.wide).year().hour().minute())"))
                    Label("Alle müssen für den neuen Termin erneut antworten", systemImage: "arrow.clockwise.circle")
                        .accessibilityIdentifier("movieNight.edit.new-answers")
                } else if model.hasChanges {
                    Text("Die bisherigen Teilnahmeantworten bleiben bestehen")
                        .accessibilityIdentifier("movieNight.edit.keeps-answers")
                } else { Text("Noch keine Änderung").foregroundStyle(theme.metadata) }
                if change.suggestedMovie != .unchanged {
                    Text(model.selectedMovie == nil ? "Film wird entfernt" : "Filmauswahl wird geändert")
                }
                if change.note != .unchanged {
                    Text(change.note == .remove ? "Notiz wird entfernt" : "Notiz wird geändert")
                }
            } else { Text("Wähle einen gültigen Termin.") }
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
    }
}
