import Foundation
internal import SwiftUI

struct MovieNightFilmPollCandidatePickerView: View {
    @ObservedObject var model: MovieNightFilmPollCreateModel
    let targets: [MovieNightEvent]
    @State private var search = ""
    @StateObject private var filters = MovieSelectionFilterSession.forNightPicker()
    @StateObject private var recommendations = MovieNightRecommendationSession()

    var body: some View {
        let snapshot = MovieNightPollPickerSnapshot(model: model, filters: filters, search: search, targets: targets)
        let result = recommendations.result(for: snapshot.request)
        let visibleRows = snapshot.rows(using: result)
        let hiddenSelectedRows = snapshot.hiddenSelectedRows
        let revision = recommendations.revision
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
            MovieSelectionFilterControls(session: filters, movies: snapshot.sourceMovies, searchText: search)
            TextField("Titel oder Jahr suchen", text: $search)
                .textFieldStyle(.roundedBorder).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.filmPoll.create.search")
            MovieNightRecommendationControls(session: recommendations, request: snapshot.request, result: result)
            Text("\(model.draft.selectedMovieIDs.count) von 2 bis 20 Filmen ausgewählt")
                .font(.subheadline.bold())
            if visibleRows.isEmpty { Text("Keine passenden Filme in dieser Quelle.").foregroundStyle(.secondary) }
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(visibleRows) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        candidate(row, snapshot: snapshot, revision: revision)
                        MovieNightRecommendationNote(id: row.id, result: result,
                            unknown: snapshot.request.key.unknown.contains(row.id))
                    }
                }
            }
            if !hiddenSelectedRows.isEmpty {
                Text("\(hiddenSelectedRows.count) ausgewählte Filme sind durch Filter oder Suche ausgeblendet. Sie bleiben für die Vorschau ausgewählt.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(hiddenSelectedRows) { row in candidate(row, snapshot: snapshot, revision: revision) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.filmPoll.create.candidates")
        .movieSelectionFilterSession(filters, movies: snapshot.sourceMovies)
        .modifier(MovieNightRecommendationBinding(session: recommendations, request: snapshot.request) {
            MovieNightPollPickerSnapshot(model: model, filters: filters, search: search).request
        })
        .onChange(of: filters.activationRevision) { _, _ in
            search = ""
            recommendations.isEnabled = false
        }
        .onChange(of: model.draft.presetID) { _, _ in filters.invalidateMetadataScope() }
    }

    private func candidate(_ row: MovieNightFilmPollCandidateRow, snapshot: MovieNightPollPickerSnapshot,
                           revision: UInt64) -> some View {
        let selected = snapshot.selected.contains(row.id)
        return Button {
            guard recommendations.revision == revision else { return }
            snapshot.toggle(row.id, search: search)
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
        .disabled(!snapshot.canToggle(row.id))
        .accessibilityLabel("\(row.ref.title), \(row.ref.year), \(selected ? "ausgewählt" : row.unavailableReason ?? "nicht ausgewählt")")
        .accessibilityHint(selected ? "Aus Auswahl entfernen" : "Zur Auswahl hinzufügen")
        .accessibilityIdentifier("movieNight.filmPoll.create.candidate.\(row.id.uuidString)")
        .recommendationFootprint(.candidate)
    }
}

#if DEBUG && targetEnvironment(simulator)
extension MovieNightFilmPollCandidatePickerView {
    init(probing model: MovieNightFilmPollCreateModel, targets: [MovieNightEvent],
         filters: MovieSelectionFilterSession, session: MovieNightRecommendationSession) {
        self.init(model: model, targets: targets)
        _filters = StateObject(wrappedValue: filters)
        _recommendations = StateObject(wrappedValue: session)
    }
}
#endif
