import Foundation

/// One local picker decision. The key is cheap to compare and deliberately
/// separate from the complete copy-on-write inputs for the background job.
@MainActor
struct MovieNightRecommendationRequest {
    nonisolated struct Key: Equatable, Sendable {
        let form: UUID
        let context: MovieRatingWriteContext
        let actor: UUID?
        let profileActivation: UUID
        let nightActivation: UUID
        let changes: UInt64
        let library: UInt64
        let term: MovieNightTermIdentity?
        let preset: UUID?
        let search: String
        let filterRevision: UUID
        let filterActivation: UUID
        let candidates: [UUID]
        let unknown: Set<UUID>
        let profileAvailable: Bool
        let issue: String?

        /// A provider expiring can change the visible pool, but must
        /// never trap an already selected film in the draft.
        func permitsRemoval(comparedWith current: Key) -> Bool {
            form == current.form && context == current.context && actor == current.actor
                && profileActivation == current.profileActivation && nightActivation == current.nightActivation
                && changes == current.changes && library == current.library && term == current.term
                && preset == current.preset && search == current.search && issue == current.issue
                && filterRevision == current.filterRevision && filterActivation == current.filterActivation
                && profileAvailable == current.profileAvailable
        }
    }

    let key: Key
    let input: MovieNightRecommendationInput?
    var issue: String? { key.issue }

    init(form: UUID, authority: MovieNightPlanningAuthority, changes: MovieNightPickerChanges,
         movies: MovieStore, users: UserStore, nights: MovieNightStore, event: MovieNightEvent?,
         preset: UUID? = nil, search: String, filters: MovieSelectionFilterSession,
         sourceMovies: [Movie], candidates: [Movie], issue: String?) {
        let term = try? event?.termIdentity()
        let problem: String?
        if let issue {
            problem = issue
        } else if !authority.isCurrent || !nights.isLoaded || nights.localPersistenceError != nil
                    || term == nil || term?.groupID != authority.context.groupId
                    || movies.isRepairingMovieCache
                    || (try? movies.requireReadableMovieCache(groupId: authority.context.groupId)) == nil {
            problem = "Der aktuelle Filmabend oder der Backlog ist nicht mehr verfügbar."
        } else if !filters.represents(sourceMovies, authority: authority) {
            problem = "Die Filmauswahl wird aktualisiert."
        } else {
            problem = nil
        }
        let source = problem == nil ? MovieTasteSource.capture(movies: movies, users: users,
            expected: authority.context, memberActivationID: authority.profileActivationID) : nil
        key = Key(form: form, context: authority.context, actor: authority.actorID,
            profileActivation: users.groupActivationID, nightActivation: nights.activationRevision,
            changes: changes.revision, library: movies.libraryRevision, term: term, preset: preset,
            search: search, filterRevision: filters.revision, filterActivation: filters.activationRevision,
            candidates: candidates.map(\.id), unknown: filters.state.isActive ? filters.unknownIDs : [],
            profileAvailable: source != nil, issue: problem)
        if problem == nil, let event {
            input = MovieNightRecommendationInput(event: event, members: users.users,
                responses: nights.responsesByGroup[event.groupId] ?? [], source: source,
                watched: movies.movies, backlog: movies.backlogMovies, candidates: candidates)
        } else {
            input = nil
        }
    }

    /// Only permute eligible slots. Keep every unavailable or historical
    /// row in its original place, even when it also carries a selection.
    func ordered<Row: Identifiable>(_ rows: [Row], using result: MovieNightRecommendationResult?) -> [Row]
        where Row.ID == UUID {
        guard let result, input != nil, result.hasEvidence,
              result.orderedIDs.count == key.candidates.count else { return rows }
        let ids = Set(key.candidates)
        guard ids.count == result.orderedIDs.count, Set(result.orderedIDs) == ids else { return rows }
        var index: [UUID: Row] = [:]
        var slots: [Int] = []
        for (offset, row) in rows.enumerated() where ids.contains(row.id) {
            guard index.updateValue(row, forKey: row.id) == nil else { return rows }
            slots.append(offset)
        }
        guard slots.count == ids.count else { return rows }
        var ordered = rows
        for (offset, id) in zip(slots, result.orderedIDs) {
            guard let row = index[id] else { return rows }
            ordered[offset] = row
        }
        return ordered
    }
}
