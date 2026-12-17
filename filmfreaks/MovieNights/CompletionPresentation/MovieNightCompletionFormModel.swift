import Combine
import Foundation

/// One transient form per presentation, over the process-owned workflow service.
/// It owns no domain data, queue, refresh task or network client.
@MainActor
final class MovieNightCompletionFormModel: ObservableObject, Identifiable {
    let id = UUID()
    let event: MovieNightEvent
    let identity: MovieNightPresentationIdentity
    let coordinator: MovieNightCompletionCoordinator
    let initialDraft: MovieNightCompletionDraft
    @Published private(set) var draft: MovieNightCompletionDraft
    @Published var showsDiscardConfirmation = false
    @Published private(set) var operationID: UUID
    @Published private(set) var isCommitting = false
    @Published private(set) var accepted = false
    @Published private(set) var invalidated = false
    @Published private(set) var message: String?
    @Published private(set) var result: MovieNightCompletionOutcome?
    @Published private var submissionLocked = false
    private var acceptedLocation: String?
    private var selectionPermit: MovieNightCompletionPermit?
    private var selectionLease: MovieNightCompletionMovieLease?
    private var observation: AnyCancellable?

    init(event: MovieNightEvent, coordinator: MovieNightCompletionCoordinator) throws {
        self.event = event
        self.coordinator = coordinator
        let identity = MovieNightPresentationIdentity(movies: coordinator.movies, users: coordinator.users, nights: coordinator.nights)
        self.identity = identity
        guard identity.isCurrent else { throw MovieNightCompletionWorkflowError.unavailable }
        guard identity.context.groupId == event.groupId,
              coordinator.nights.events(for: event.groupId).first(where: { $0.id == event.id }) == event
        else { throw MovieNightCompletionWorkflowError.eventChanged }
        let saved = try coordinator.presentationIntent(eventID: event.id, context: identity.context)
        let initial: MovieNightCompletionDraft
        let operation: UUID
        var initialMessage: String?
        var isInvalid = false
        if let saved {
            initial = .init(choice: saved.moviePlan.movieID.map { .movie($0) } ?? .withoutMovie,
                watchedDate: saved.completion.watchedDate, location: saved.completion.location ?? "")
            operation = saved.id
            initialMessage = saved.pauseReason ?? "Ein Teilauftrag ist bereits angenommen. Fortsetzen verwendet denselben Vorgang."
            if saved.completion.actorUserID != coordinator.users.selectedUser?.id {
                isInvalid = true
                initialMessage = "Dieser Abschluss gehört zu einem anderen Mitglied. Wähle das ursprüngliche Profil und öffne den Filmabend erneut."
            }
        } else {
            guard event.completionPayload == nil, event.status != .cancelled,
                  event.proposedStart <= coordinator.now() else { throw MovieNightCompletionWorkflowError.eventChanged }
            let choice: MovieNightCompletionDraft.Choice
            if let id = event.suggestedMovie?.movieId,
               (try? coordinator.movies.completionMovieSource(id: id, context: identity.context)) != nil {
                choice = .movie(id)
            } else { choice = .unresolved }
            initial = .init(choice: choice, watchedDate: event.proposedStart, location: "")
            operation = UUID()
        }
        initialDraft = initial
        draft = initial
        operationID = operation
        accepted = saved != nil
        acceptedLocation = saved?.completion.location
        invalidated = isInvalid
        message = initialMessage
        captureSelection()
        observation = identity.$isRetired.dropFirst().sink { [weak self] retired in
            guard retired, let self else { return }
            self.invalidated = true
            self.message = "Gruppe oder Profil wurde geändert. Schließe das Formular und öffne es im aktuellen Kontext erneut. Angenommene Arbeit bleibt erhalten."
        }
    }

    var hasChanges: Bool { draft != initialDraft }
    var requiresContinuation: Bool { accepted || submissionLocked }
    var protectsDismissal: Bool { isCommitting || hasChanges || requiresContinuation }

    func requestDiscardConfirmation() {
        guard !isCommitting, protectsDismissal else { return }
        showsDiscardConfirmation = true
    }

    var canEdit: Bool { !isCommitting && !requiresContinuation && !invalidated && identity.isCurrent }
    var canConfirm: Bool {
        !isCommitting && !invalidated && identity.isCurrent && draft.choice != .unresolved
            && selectionIssue == nil && coordinator.users.selectedUser != nil
            && result?.isLocallyComplete != true
    }

    var selectedSource: (movie: Movie, isBacklog: Bool)? {
        guard identity.isCurrent, let id = draft.movieID else { return nil }
        return try? coordinator.movies.completionMovieSource(id: id, context: identity.context)
    }

    var selectionIssue: String? {
        guard !invalidated, identity.isCurrent else { return "Die ursprüngliche Gruppe oder Profilauswahl ist nicht mehr gültig." }
        if coordinator.users.selectedUser == nil { return "Wähle über die bestehende Mitgliedsauswahl ein Profil und öffne den Abschluss erneut." }
        guard let movieID = draft.movieID else {
            if draft.choice == .unresolved {
                return event.suggestedMovie == nil
                    ? "Wähle den tatsächlichen Film oder ausdrücklich Ohne Film abschließen."
                    : "Der vorgeschlagene Film ist nicht mehr in dieser Gruppe verfügbar. Wähle einen anderen Film oder Ohne Film abschließen."
            }
            return nil
        }
        if !requiresContinuation, selectionPermit?.isValid == false {
            return "Der gewählte Film oder seine Liste wurde inzwischen geändert. Bitte wähle den aktuellen Film erneut oder Ohne Film abschließen."
        }
        do { _ = try coordinator.movies.completionMovieSource(id: movieID, context: identity.context); return nil }
        catch { return error.localizedDescription }
    }

    func edit(_ update: (inout MovieNightCompletionDraft) -> Void) {
        guard canEdit else { return }
        let previousChoice = draft.choice
        update(&draft)
        if draft.choice != previousChoice { captureSelection() }
        message = nil
        result = nil
    }

    func select(_ choice: MovieNightCompletionDraft.Choice) {
        guard canEdit else { return }
        edit { $0.choice = choice }
        captureSelection()
    }

    private func captureSelection() {
        selectionLease = nil
        selectionPermit = nil
        if let id = draft.movieID, !accepted {
            let permit = MovieNightCompletionPermit()
            selectionPermit = permit
            selectionLease = MovieNightCompletionMovieLease(movies: coordinator.movies, movieID: id, permit: permit)
        }
    }

    func choices(isBacklog: Bool) -> [Movie] {
        guard identity.isCurrent else { return [] }
        let values = isBacklog ? coordinator.movies.backlogMovies : coordinator.movies.movies
        return values.filter { movie in
            guard let source = try? coordinator.movies.completionMovieSource(id: movie.id, context: identity.context) else { return false }
            return source.isBacklog == isBacklog
        }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    func confirm() async {
        guard canConfirm else { return }
        isCommitting = true
        defer { isCommitting = false }
        let submissionID = id
        do {
            if let saved = try coordinator.presentationIntent(eventID: event.id, context: identity.context) {
                guard saved.completion.actorUserID == coordinator.users.selectedUser?.id,
                      saved.moviePlan.movieID == draft.movieID,
                      saved.completion.watchedDate == draft.watchedDate,
                      saved.completion.location == (accepted ? acceptedLocation : draft.normalizedLocation) else {
                    throw MovieNightCompletionWorkflowError.eventChanged
                }
                accepted = true
                acceptedLocation = saved.completion.location
                operationID = saved.id
            }
            if !accepted, coordinator.nights.events(for: event.groupId).first(where: { $0.id == event.id }) != event {
                throw MovieNightCompletionWorkflowError.eventChanged
            }
            let request = try coordinator.prepare(eventID: event.id, operationID: operationID,
                movieID: draft.movieID, watchedDate: draft.watchedDate,
                location: accepted ? acceptedLocation : draft.normalizedLocation)
            guard identity.isCurrent, !invalidated else { return }
            submissionLocked = true
            let outcome = await coordinator.complete(request)
            guard id == submissionID, identity.isCurrent, !invalidated, !Task.isCancelled else { return }
            guard coordinator.isCurrent(request) else {
                message = "Die ursprüngliche Anfrage oder Schreibberechtigung ist nicht mehr gültig. Fortsetzen prüft den gespeicherten Vorgang erneut; bereits angenommene Schritte bleiben erhalten."
                return
            }
            result = outcome
            message = outcome.message
            if let intent = try coordinator.presentationIntent(eventID: event.id, context: identity.context) {
                accepted = true
                acceptedLocation = intent.completion.location
                operationID = intent.id
            } else { submissionLocked = false }
        } catch {
            guard identity.isCurrent, !invalidated, !Task.isCancelled else { return }
            message = error.localizedDescription
        }
    }
}
