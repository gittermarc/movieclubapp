import Foundation

/// A selection remains in the draft even when search, preset membership
/// or availability changes. Only the current, selectable slots may move.
@MainActor
struct MovieNightPollPickerSnapshot {
    typealias Row = MovieNightFilmPollCandidateRow
    let visibleRows: [Row]
    let hiddenSelectedRows: [Row]
    let sourceMovies: [Movie]
    let request: MovieNightRecommendationRequest
    let selected: Set<UUID>
    private let eligible: Set<UUID>
    private let model: MovieNightFilmPollCreateModel
    private let filters: MovieSelectionFilterSession

    init(model: MovieNightFilmPollCreateModel, filters: MovieSelectionFilterSession,
         search: String, targets: [MovieNightEvent]? = nil) {
        self.model = model
        self.filters = filters
        let rows = model.candidateRows
        let selected = Set(model.draft.selectedMovieIDs)
        self.selected = selected
        let sourceIDs = Set(rows.filter { $0.availability == .available }.map(\.id))
        let backlog = model.movies.backlogMovies
        let source = MovieRouletteBacklogIndex(backlogMovies: backlog, activeGroupId: model.groupID)
            .presetManagementMovies.filter { sourceIDs.contains($0.id) }
        sourceMovies = source

        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = rows.filter {
            ($0.availability != .available || filters.includes($0.id)) &&
                (query.isEmpty || $0.ref.title.localizedCaseInsensitiveContains(query)
                 || $0.ref.year.localizedCaseInsensitiveContains(query))
        }
        visibleRows = visible
        let shown = Set(visible.map(\.id))
        hiddenSelectedRows = rows.filter { selected.contains($0.id) && !shown.contains($0.id) }

        let preset = Self.presetIDs(model)
        let indexed = Dictionary(grouping: backlog, by: \.id)
        let counts = Dictionary(grouping: rows, by: \.id)
        let watched = Set(model.movies.movies.map(\.id))
        let choices = visible.compactMap { row -> Movie? in
            guard row.availability == .available, row.sourceIssue == nil, counts[row.id]?.count == 1,
                  preset?.contains(row.id) != false, !watched.contains(row.id),
                  let values = indexed[row.id], values.count == 1 else { return nil }
            return values.first
        }
        eligible = Set(choices.map(\.id))
        let event = model.currentEvent
        let issue: String?
        if !model.canEdit || model.presentationIdentity?.isCurrent == false {
            issue = "Die Berechtigung für diese Abstimmung ist nicht mehr aktuell."
        } else if model.targetWasInvalidated || event == nil
                    || !(targets?.contains(where: { $0 == event }) ?? model.permitsCurrentTarget(event)) {
            issue = "Wähle einen aktuellen eigenen Filmabend als Ziel."
        } else if model.draft.presetID != nil && preset == nil {
            issue = "Wähle eine gültige gespeicherte Auswahl oder den aktuellen Backlog."
        } else {
            issue = nil
        }
        request = MovieNightRecommendationRequest(form: model.id, authority: model.openingAuthority,
            changes: model.pickerChanges, movies: model.movies, users: model.users, nights: model.nights,
            event: event, preset: model.draft.presetID, search: search, filters: filters,
            sourceMovies: source, candidates: choices, issue: issue)
    }

    /// The display catalog may fall back to a historical preset. That
    /// fallback and rows appended for removal never authorize an addition.
    private static func presetIDs(_ model: MovieNightFilmPollCreateModel) -> Set<UUID>? {
        guard let id = model.draft.presetID else { return nil }
        let matches = (model.nights.presetsByGroup[model.groupID] ?? []).filter { $0.id == id }
        guard matches.count == 1, matches.first?.groupId == model.groupID,
              let preset = model.currentPreset else { return nil }
        return Set(preset.movieRefs.map(\.movieId))
    }

    func rows(using result: MovieNightRecommendationResult?) -> [Row] {
        request.ordered(visibleRows, using: result)
    }

    func canToggle(_ id: UUID) -> Bool {
        model.canEdit && model.presentationIdentity?.isCurrent != false &&
            (selected.contains(id) || (request.input != nil && eligible.contains(id)
                && selected.count < MovieNightFilmPollLimits.maximumOptions))
    }

    @discardableResult
    func toggle(_ id: UUID, search: String) -> Bool {
        let wasSelected = selected.contains(id)
        let key = request.key
        guard canToggle(id), model.draft.selectedMovieIDs.contains(id) == wasSelected,
              filters.canUseSelection(activation: key.filterActivation), filters.revision == key.filterRevision,
              model.pickerChanges.revision == key.changes, model.movies.libraryRevision == key.library,
              model.draft.presetID == key.preset, search == key.search else { return false }
        if !wasSelected {
            guard filters.admitCandidate(id, expectedRevision: key.filterRevision,
                                         expectedActivation: key.filterActivation) else { return false }
        }
        let latest = Self(model: model, filters: filters, search: search)
        let valid = wasSelected ? key.permitsRemoval(comparedWith: latest.request.key) : latest.request.key == key
        guard valid, latest.canToggle(id) else { return false }
        model.toggle(id)
        return model.draft.selectedMovieIDs.contains(id) != wasSelected
    }
}
