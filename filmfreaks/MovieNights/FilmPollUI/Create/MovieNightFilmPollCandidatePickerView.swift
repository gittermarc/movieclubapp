import Foundation
internal import SwiftUI

struct MovieNightFilmPollCandidatePickerView: View {
    @ObservedObject var model: MovieNightFilmPollCreateModel
    @State private var search = ""
    @StateObject private var filters = MovieSelectionFilterSession()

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
            MovieSelectionFilterControls(session: filters, movies: sourceMovies, searchText: search)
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
            if !hiddenSelectedRows.isEmpty {
                Text("\(hiddenSelectedRows.count) ausgewählte Filme sind durch Filter oder Suche ausgeblendet. Sie bleiben für die Vorschau ausgewählt.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(hiddenSelectedRows) { row in candidate(row) }
            }
        }
        .accessibilityIdentifier("movieNight.filmPoll.create.candidates")
        .movieSelectionFilterSession(filters, movies: sourceMovies)
        .onChange(of: filters.activationRevision) { _, _ in search = "" }
        .onChange(of: model.draft.presetID) { _, _ in filters.invalidateMetadataScope() }
    }

    private var sourceMovies: [Movie] {
        let ids = Set(model.candidateRows.filter { $0.availability == .available }.map(\.id))
        return MovieRouletteBacklogIndex(backlogMovies: model.movies.backlogMovies,
            activeGroupId: model.groupID).presetManagementMovies.filter { ids.contains($0.id) }
    }

    private var hiddenSelectedRows: [MovieNightFilmPollCandidateRow] {
        let visible = Set(visibleRows.map(\.id))
        return model.candidateRows.filter { model.draft.selectedMovieIDs.contains($0.id) && !visible.contains($0.id) }
    }

    private var visibleRows: [MovieNightFilmPollCandidateRow] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.candidateRows.filter {
            ($0.availability != .available || filters.includes($0.id)) &&
                (query.isEmpty || $0.ref.title.localizedCaseInsensitiveContains(query)
                || $0.ref.year.localizedCaseInsensitiveContains(query))
        }
    }

    private func candidate(_ row: MovieNightFilmPollCandidateRow) -> some View {
        let selected = model.draft.selectedMovieIDs.contains(row.id)
        let activation = filters.activationRevision
        let decision = filters.revision
        return Button {
            guard filters.canUseSelection(activation: activation),
                  selected || filters.admitCandidate(row.id, expectedRevision: decision,
                    expectedActivation: activation) else { return }
            model.toggle(row.id)
        } label: {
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
