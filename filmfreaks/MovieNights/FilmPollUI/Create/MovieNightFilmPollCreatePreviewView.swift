import Foundation
internal import SwiftUI

struct MovieNightFilmPollCreatePreviewView: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightFilmPollCreateModel

    var body: some View {
        let invitation = model.effectiveInvitation
        VStack(alignment: .leading, spacing: 12) {
            Text("Vorschau").font(.headline).accessibilityAddTraits(.isHeader)
            Text(invitation.title).font(.body.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.filmPoll.create.preview.title")
            if let note = invitation.note {
                Text(note).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.filmPoll.create.preview.note")
            }
            Text("Diese Auswahl wird für die Abstimmung festgehalten. Deine gespeicherte Auswahl bleibt bestehen.")
                .font(.callout)
            Text("Nach der Veröffentlichung bleiben die Kandidaten unveränderlich. Die Abstimmung wählt noch keinen endgültigen Film.")
                .font(.callout).foregroundStyle(theme.metadata)
            ForEach(model.selectedRows) { row in
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(row.ref.title) (\(row.ref.year))").font(.body.weight(.semibold))
                        .accessibilityIdentifier("movieNight.filmPoll.create.preview.\(row.id.uuidString)")
                    if let reason = row.unavailableReason { Text(reason).font(.callout) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            Toggle("Ich habe die zulässigen Kandidaten in der Vorschau geprüft", isOn: Binding(
                get: { model.draft.confirmsCandidates }, set: { value in model.edit { $0.confirmsCandidates = value } }))
                .frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.filmPoll.create.confirmCandidates")
        }
        .padding(14).movieNightCardSurface()
    }
}
