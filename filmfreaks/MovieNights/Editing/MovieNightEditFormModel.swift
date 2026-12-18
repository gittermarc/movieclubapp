import Combine
import Foundation

/// One in-memory form over the supplied owners. No persistence, refresh or
/// mutation logic is implemented here; all writes use MovieNightStore.apply.
@MainActor
final class MovieNightEditFormModel: ObservableObject, Identifiable {
    let id = UUID()
    let identity: MovieNightPresentationIdentity
    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let completion: MovieNightCompletionCoordinator?
    let openingAuthority: MovieNightPlanningAuthority
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority
    let now: @MainActor () -> Date
    @Published private(set) var baseline: MovieNightEvent
    let pickerChanges: MovieNightPickerChanges
    @Published private(set) var draft: MovieNightEditDraft {
        didSet {
            if oldValue.start != draft.start { pickerChanges.advance() }
        }
    }
    @Published private(set) var requiresReview = false
    @Published private(set) var isSaving = false
    @Published private(set) var outcome: MovieNightPlanningOutcome?
    @Published private(set) var message: String?
    @Published private(set) var isComplete = false
    @Published private var workflowIssue: String?
    private(set) var submission: MovieNightEventChange?
    private var selectionPermit: MovieNightCompletionPermit?
    private var selectionLease: MovieNightCompletionMovieLease?
    private(set) var pickerSelectionRevision: UInt64 = 0
    private var observations: [AnyCancellable] = []

    init(event: MovieNightEvent, movies: MovieStore, users: UserStore, nights: MovieNightStore,
         completion: MovieNightCompletionCoordinator? = nil,
         authority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         now: @escaping @MainActor () -> Date = { Date() }) throws {
        self.movies = movies
        self.users = users
        self.nights = nights
        self.completion = completion
        pickerChanges = MovieNightPickerChanges(nights: nights, users: users, observesPresets: false)
        makeAuthority = authority
        let initialAuthority = authority()
        openingAuthority = initialAuthority
        self.now = now
        let presentationIdentity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        identity = presentationIdentity
        guard presentationIdentity.isCurrent, initialAuthority.isCurrent, presentationIdentity.context.groupId == event.groupId else {
            throw MovieNightPlanningError.invalidContext
        }
        if let issue = nights.editingIssue(for: event, actorID: initialAuthority.actorID) {
            throw MovieNightEditUnavailable(message: issue)
        }
        baseline = event
        draft = MovieNightEditDraft(event: event)
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving, !self.isComplete else { return }
            let current = groups[self.baseline.groupId]?.first { $0.id == self.baseline.id }
            if current.map({ (try? MovieNightEventChange.matches($0, self.baseline)) != true }) ?? true {
                self.requiresReview = true
            }
        })
        // Forward store notifications for live choices, availability and journal
        // feedback; these subscriptions start no work and capture no new rights.
        for publisher in [movies.objectWillChange, users.objectWillChange, nights.objectWillChange, identity.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
        if let completion {
            observations.append(completion.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() })
            observations.append(completion.$outcomes.dropFirst().sink { [weak self] _ in self?.readWorkflowAvailability() })
            observations.append(completion.$journalIssue.dropFirst().sink { [weak self] _ in self?.readWorkflowAvailability() })
        }
    }

    var isCurrent: Bool { identity.isCurrent && openingAuthority.isCurrent }
    var latest: MovieNightEvent? { nights.events(for: baseline.groupId).first { $0.id == baseline.id } }
    var hasChanges: Bool {
        guard let change = try? draft.change(from: baseline, operationID: id, at: baseline.updatedAt) else { return true }
        return change.proposedStart != nil || change.note != .unchanged || change.suggestedMovie != .unchanged
    }
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var canEdit: Bool { isCurrent && !isSaving && !needsStorageRetry && !isComplete }
    var selectedMovie: MovieNightMovieRef? { draft.movie.applying(to: baseline.suggestedMovie) }
    var choices: [Movie] {
        guard isCurrent, !movies.isRepairingMovieCache,
              (try? movies.requireReadableMovieCache(groupId: baseline.groupId)) != nil else { return [] }
        return MovieNightEditMovieCatalog.choices(backlog: movies.backlogMovies, watched: movies.movies, groupID: baseline.groupId)
    }

    var selectionIssue: String? {
        guard case .set(let ref) = draft.movie, ref != baseline.suggestedMovie else { return nil }
        guard selectionPermit?.isValid == true, choices.contains(where: { MovieNightMovieRef(movie: $0) == ref }) else {
            return "Der neu gewählte Film ist nicht mehr unverändert im Backlog verfügbar. Wähle einen aktuellen Film erneut oder entferne die Auswahl."
        }
        return nil
    }

    var historicalMovieNotice: String? {
        guard let ref = selectedMovie, ref == baseline.suggestedMovie else { return nil }
        if movies.movies.contains(where: { $0.id == ref.movieId }) {
            return "Der bisher vorgeschlagene Film ist inzwischen gesehen. Der alte Bezug bleibt erhalten, solange du ihn nicht ausdrücklich änderst."
        }
        if !choices.contains(where: { $0.id == ref.movieId }) {
            return "Der bisher vorgeschlagene Film ist nicht mehr im Backlog verfügbar. Der alte Bezug bleibt erhalten; er legt keinen Film neu an."
        }
        return nil
    }

    var currentIssue: String? {
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang wurde geändert. Schließe das Formular und öffne den Filmabend erneut. Die Eingaben werden keiner anderen Gruppe zugeordnet." }
        guard let latest else { return "Der Filmabend wurde entfernt. Die Eingaben bleiben hier sichtbar." }
        let key = MovieNightCompletion.storageKey(eventID: baseline.id, groupID: baseline.groupId)
        if completion?.running[key] != nil { return MovieNightPlanningError.completionInProgress.localizedDescription }
        return nights.editingIssue(for: latest, actorID: openingAuthority.actorID, checkWorkflow: false) ?? workflowIssue
    }

    var canSave: Bool {
        isCurrent && !isSaving && !isComplete && hasChanges
            && (needsStorageRetry || (!requiresReview && currentIssue == nil && selectionIssue == nil))
            && (try? draft.change(from: baseline, operationID: id, at: baseline.updatedAt)) != nil
    }

    var canReview: Bool { canEdit && requiresReview && currentIssue == nil }

    func edit(_ update: (inout MovieNightEditDraft) -> Void) {
        guard canEdit else { return }
        update(&draft)
        outcome = nil
        message = nil
    }

    func select(_ movie: MovieNightMovieRef?) {
        guard canEdit else { return }
        pickerSelectionRevision &+= 1
        edit { $0.movie = movie.map { .set($0) } ?? .remove }
        selectionLease = nil
        selectionPermit = nil
        if let movie, movie != baseline.suggestedMovie {
            let permit = MovieNightCompletionPermit()
            selectionPermit = permit
            selectionLease = MovieNightCompletionMovieLease(movies: movies, movieID: movie.movieId, permit: permit)
        }
    }

    func reviewLatest() {
        guard canReview, let latest else { return }
        readWorkflowAvailability()
        guard currentIssue == nil else { return }
        do {
            draft = try draft.reviewing(latest, previous: baseline)
            baseline = latest
            requiresReview = false
            outcome = nil
            message = "Der angezeigte aktuelle Stand ist jetzt die Ausgangslage. Prüfe deine Änderungen und speichere erneut."
        } catch { message = error.localizedDescription }
    }

    private func readWorkflowAvailability() {
        guard !isSaving, isCurrent else { return }
        do {
            let blocked = try nights.planningIsBlocked?(baseline.groupId, baseline.id) == true
            workflowIssue = blocked ? MovieNightPlanningError.completionInProgress.localizedDescription : nil
        } catch { workflowIssue = error.localizedDescription }
    }

    func save() async -> MovieNightPlanningOutcome? {
        guard canSave else { return nil }
        isSaving = true
        defer { isSaving = false }
        do {
            let change = try submission ?? draft.change(from: baseline, operationID: UUID(), at: now())
            submission = change
            let authority = makeAuthority()
            guard isCurrent, authority.isCurrent, authority.context == identity.context else { return nil }
            let result = await nights.apply(change, authority: authority)
            guard isCurrent, !Task.isCancelled else { return nil }
            outcome = result
            message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync:
                isComplete = true
            case .unchanged:
                submission = nil
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Mit Speicherung prüfen wird derselbe Auftrag erneut gelesen oder gesichert."
            case .conflict:
                submission = nil
                requiresReview = true
            case .permissionDenied, .invalidContext:
                submission = nil
            }
            return result
        } catch {
            message = error.localizedDescription
            return nil
        }
    }
}

private nonisolated struct MovieNightEditUnavailable: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
