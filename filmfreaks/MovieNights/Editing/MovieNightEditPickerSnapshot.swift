import Foundation

@MainActor
struct MovieNightEditPickerSnapshot {
    let sourceMovies: [Movie]
    let visibleMovies: [Movie]
    let request: MovieNightRecommendationRequest
    let canSelect: Bool
    private let model: MovieNightEditFormModel
    private let filters: MovieSelectionFilterSession
    private let selectionRevision: UInt64

    init(model: MovieNightEditFormModel, filters: MovieSelectionFilterSession, search: String) {
        self.model = model
        self.filters = filters
        selectionRevision = model.pickerSelectionRevision
        let source = model.choices
        sourceMovies = source
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = source.filter { movie in
            filters.includes(movie.id) && (query.isEmpty || movie.title.localizedCaseInsensitiveContains(query)
                || movie.year.localizedCaseInsensitiveContains(query))
        }
        visibleMovies = visible
        let events = (model.nights.eventsByGroup[model.baseline.groupId] ?? []).filter { $0.id == model.baseline.id }
        let event = events.count == 1 ? events.first : nil
        let current = model.canEdit && model.identity.isCurrent && !model.requiresReview
            && model.currentIssue == nil && model.nights.localPersistenceError == nil
            && event.map { (try? MovieNightEventChange.matches($0, model.baseline)) == true } == true
        canSelect = current
        let issue: String?
        if !current {
            issue = "Prüfe zuerst den aktuellen Stand des Filmabends."
        } else if let term = try? event?.termIdentity(),
                  (try? MovieNightTermIdentity.milliseconds(model.draft.start)) == term.startMilliseconds {
            issue = nil
        } else {
            // A proposed move does not disable normal manual selection.
            issue = "Der Beginn wurde geändert. Für den neuen Termin liegen noch keine gültigen Zusagen vor."
        }
        request = MovieNightRecommendationRequest(form: model.id, authority: model.openingAuthority,
            changes: model.pickerChanges, movies: model.movies, users: model.users, nights: model.nights,
            event: event, search: search, filters: filters, sourceMovies: source, candidates: visible, issue: issue)
    }

    func rows(using result: MovieNightRecommendationResult?) -> [Movie] {
        request.ordered(visibleMovies, using: result)
    }

    /// Check the exact source once more, then let the existing editor
    /// acquire its movie lease. Clearing a selection needs no provider data.
    @discardableResult
    func select(_ id: UUID?, search: String) -> Bool {
        let key = request.key
        guard canSelect, model.canEdit, selectionRevision == model.pickerSelectionRevision,
              filters.canUseSelection(activation: key.filterActivation),
              search == key.search else { return false }
        if let id {
            guard visibleMovies.contains(where: { $0.id == id }),
                  filters.admitCandidate(id, expectedRevision: key.filterRevision,
                                         expectedActivation: key.filterActivation) else { return false }
        }
        let current = Self(model: model, filters: filters, search: search)
        guard current.canSelect else { return false }
        if let id {
            guard current.request.key == key,
                  filters.represents(current.sourceMovies, authority: model.openingAuthority),
                  let movie = current.visibleMovies.first(where: { $0.id == id }) else { return false }
            model.select(MovieNightMovieRef(movie: movie))
        } else {
            guard key.permitsRemoval(comparedWith: current.request.key) else { return false }
            model.select(nil)
        }
        return model.pickerSelectionRevision != selectionRevision
    }
}
