import Foundation
internal import SwiftUI

struct MovieNightFilmPollCandidatePickerView: View {
    @ObservedObject var model: MovieNightFilmPollCreateModel
    @State private var search = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kandidaten zusammenstellen").font(.headline).accessibilityAddTraits(.isHeader)
            Picker("Quelle", selection: Binding(get: { model.draft.presetID }, set: { model.useSource(presetID: $0) })) {
                Text("Aktueller Backlog").tag(Optional<UUID>.none)
                if let id = model.draft.presetID, model.currentPreset == nil {
                    Text("Auswahl nicht mehr verfügbar").tag(Optional(id))
                }
                ForEach(model.presets) { preset in
                    Text(preset.displayName).tag(Optional(preset.id))
                }
            }
            .pickerStyle(.menu).frame(minHeight: 44)
            TextField("Titel oder Jahr suchen", text: $search)
                .textFieldStyle(.roundedBorder).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.filmPoll.create.search")
            Text("\(model.draft.selectedMovieIDs.count) von 2 bis 20 Filmen ausgewählt")
                .font(.subheadline.bold())
            if visibleRows.isEmpty { Text("Keine passenden Filme in dieser Quelle.").foregroundStyle(.secondary) }
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(visibleRows) { row in
                    candidate(row)
                }
            }
        }
        .accessibilityIdentifier("movieNight.filmPoll.create.candidates")
    }

    private var visibleRows: [MovieNightFilmPollCandidateRow] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.candidateRows.filter {
            query.isEmpty || $0.ref.title.localizedCaseInsensitiveContains(query)
                || $0.ref.year.localizedCaseInsensitiveContains(query)
        }
    }

    private func candidate(_ row: MovieNightFilmPollCandidateRow) -> some View {
        let selected = model.draft.selectedMovieIDs.contains(row.id)
        return Button { model.toggle(row.id) } label: {
            HStack(alignment: .top, spacing: 12) {
                GoalPosterTileView(posterURL: row.ref.posterURL, size: .init(width: 40, height: 60), cornerRadius: 10)
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.ref.title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                    Text(row.ref.year).font(.footnote).foregroundStyle(.secondary)
                    if let reason = row.unavailableReason {
                        Text(reason).font(.callout).foregroundStyle(.secondary)
                    }
                    if selected { Text("Ausgewählt").font(.caption.bold()) }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!model.canEdit || (!selected && (row.availability != .available || model.draft.selectedMovieIDs.count >= 20)))
        .accessibilityLabel("\(row.ref.title), \(row.ref.year), \(selected ? "ausgewählt" : row.unavailableReason ?? "nicht ausgewählt")")
        .accessibilityHint(selected ? "Aus Auswahl entfernen" : "Zur Auswahl hinzufügen")
        .accessibilityIdentifier("movieNight.filmPoll.create.candidate.\(row.id.uuidString)")
    }
}
