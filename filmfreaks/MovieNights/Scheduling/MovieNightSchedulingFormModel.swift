import Combine
import Foundation

/// A transient confirmation over the existing stores and original admission.
/// A failed read-back retains the exact command and operation ID for retry.
@MainActor
final class MovieNightSchedulingFormModel: ObservableObject, Identifiable {
    let id = UUID()
    let baseline: MovieNightEvent
    let releasesScheduling: Bool
    let identity: MovieNightPresentationIdentity
    let authority: MovieNightPlanningAuthority
    private let nights: MovieNightStore
    private let users: UserStore
    private let completion: MovieNightCompletionCoordinator?
    private let now: @MainActor () -> Date
    private var observations: [AnyCancellable] = []
    private(set) var submission: MovieNightEventChange?
    @Published private(set) var isSaving = false
    @Published private(set) var isComplete = false
    @Published private(set) var requiresReopening = false
    @Published private(set) var outcome: MovieNightPlanningOutcome?

    init(event: MovieNightEvent, releasesScheduling: Bool, movies: MovieStore,
         users: UserStore, nights: MovieNightStore,
         completion: MovieNightCompletionCoordinator? = nil,
         authority: MovieNightPlanningAuthority,
         now: @escaping @MainActor () -> Date = { Date() }) throws {
        baseline = event
        self.releasesScheduling = releasesScheduling
        self.users = users
        self.nights = nights
        self.completion = completion
        self.authority = authority
        self.now = now
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        guard identity.isCurrent, authority.isCurrent,
              identity.context.groupId == event.groupId else { throw MovieNightPlanningError.invalidContext }
        guard authority.actorID == event.proposerUserId else { throw MovieNightPlanningError.permissionDenied }
        if let issue = nights.editingIssue(for: event, actorID: authority.actorID) {
            throw MovieNightSchedulingUnavailable(message: issue)
        }
        if let issue = event.schedulingIssue { throw MovieNightSchedulingUnavailable(message: issue) }
        guard event.hasExplicitScheduling == releasesScheduling else { throw MovieNightPlanningError.conflict }
        for publisher in [movies.objectWillChange, nights.objectWillChange, users.objectWillChange, identity.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
        if let completion {
            observations.append(completion.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    var isCurrent: Bool { identity.isCurrent && authority.isCurrent }
    var needsStorageRetry: Bool {
        guard let outcome else { return false }
        if case .storageFailure = outcome { return submission != nil }
        return false
    }
    var counts: MovieNightEffectiveResponses.Counts {
        MovieNightEffectiveResponses.counts(event: baseline,
            responses: nights.responses(for: baseline.groupId, eventId: baseline.id),
            members: users.currentGroupId == baseline.groupId ? Set(users.users.map(\.id)) : [])
    }
    var responseSummary: String {
        let value = counts
        return "\(value.accepted) dabei · \(value.declined) abgesagt · \(value.open) offen"
    }
    var title: String { releasesScheduling ? "Festlegung aufheben" : "Termin festlegen" }
    var explanation: String {
        releasesScheduling
            ? "Die ausdrückliche Festlegung wird aufgehoben. Bei weiterhin einstimmigen Zusagen bleibt der Abend automatisch geplant; sonst wird er zum Vorschlag. Teilnahmeantworten bleiben erhalten."
            : "Der Termin wird auch mit offenen Antworten oder Absagen festgelegt. Niemandem wird stellvertretend zugesagt. Alle können ihre eigene Antwort bis zum Abschluss ändern."
    }
    var currentIssue: String? {
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang wurde geändert. Schließe die Bestätigung und öffne den Filmabend erneut." }
        let key = MovieNightCompletion.storageKey(eventID: baseline.id, groupID: baseline.groupId)
        if completion?.running[key] != nil { return MovieNightPlanningError.completionInProgress.localizedDescription }
        if requiresReopening { return "Der Auftrag wurde nicht übernommen. Schließe die Bestätigung und prüfe den aktuellen Filmabend erneut." }
        // An ambiguous IO result must retry the same intent even if its bytes
        // were already accepted on disk but not yet published to the UI.
        if needsStorageRetry { return nil }
        return nights.editingIssue(for: baseline, actorID: authority.actorID, checkWorkflow: false)
    }
    var canSave: Bool { isCurrent && !isSaving && !isComplete && currentIssue == nil }

    func save() async -> MovieNightPlanningOutcome? {
        guard canSave else { return nil }
        if submission == nil {
            let value = counts
            let automatic = MovieNightEffectiveResponses.automaticStatus(accepted: value.accepted,
                members: value.accepted + value.declined + value.open)
            submission = MovieNightEventChange(baseline: baseline,
                scheduling: releasesScheduling ? .release(automaticStatus: automatic) : .establish,
                requestedAt: now())
        }
        guard let submission else { return nil }
        isSaving = true
        defer { isSaving = false }
        let result: MovieNightPlanningOutcome
        if releasesScheduling { result = await nights.release(submission, authority: authority) }
        else { result = await nights.establish(submission, authority: authority) }
        guard isCurrent, !Task.isCancelled else { return nil }
        outcome = result
        switch result {
        case .confirmed, .acceptedPendingSync, .unchanged: isComplete = true
        case .storageFailure: break
        case .conflict, .permissionDenied, .invalidContext: requiresReopening = true
        }
        return result
    }
}

private nonisolated struct MovieNightSchedulingUnavailable: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
