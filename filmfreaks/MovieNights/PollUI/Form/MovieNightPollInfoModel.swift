import Combine
import Foundation

@MainActor
final class MovieNightPollInfoModel: ObservableObject {
    let id = UUID()
    let openingAuthority: MovieNightPlanningAuthority
    let nights: MovieNightStore
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority
    let now: @MainActor () -> Date
    let perform: @MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    @Published private(set) var baseline: MovieNightPoll
    @Published private(set) var title: String
    @Published private(set) var note: String
    @Published private(set) var requiresReview = false
    @Published private(set) var isSaving = false
    @Published private(set) var isComplete = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var filmTargetWasRetired = false
    private(set) var submission: MovieNightPollCommand?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        baseline = poll
        title = poll.title
        note = poll.note ?? ""
        openingAuthority = authority
        self.nights = nights
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { command, authority in await nights.performPoll(command, authority: authority, now: now()) }
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving, !self.isComplete else { return }
            let matches = (groups[self.baseline.groupId] ?? []).filter { $0.id == self.baseline.id }
            if matches.count != 1 || matches.first != self.baseline { self.requiresReview = true }
        })
        observations.append(nights.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() })
        if let content = try? poll.filmContent() {
            observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
                guard let self else { return }
                let events = (groups[poll.groupId] ?? []).filter { $0.id == content.eventID }
                if events.count != 1 || (try? MovieNightFilmPollEventEligibility.validate(poll,
                    event: events.first, actorID: authority.actorID ?? poll.creatorID, creating: false)) == nil {
                    self.filmTargetWasRetired = true
                }
            })
        }
    }

    var isCurrent: Bool { openingAuthority.isCurrent }
    var latest: MovieNightPoll? {
        let values = (nights.pollsByGroup[baseline.groupId] ?? []).filter { $0.id == baseline.id }
        return values.count == 1 ? values.first : nil
    }
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var hasChanges: Bool { !isComplete && (title != baseline.title || note != (baseline.note ?? "")) }
    var protectsDismissal: Bool { isSaving || hasChanges || needsStorageRetry }
    var availabilityIssue: String? {
        guard !permissionWasDenied else { return "Der Schreibzugang wurde abgelehnt. Öffne die Abstimmung nach Klärung der Gruppenrechte erneut. Deine Texte bleiben hier erhalten." }
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang wurde geändert. Schließe das Formular und öffne die ursprüngliche Abstimmung erneut." }
        guard openingAuthority.actorID == baseline.creatorID else { return "Nur der Ersteller kann diese Abstimmung ändern oder abbrechen." }
        guard let latest else { return "Die Abstimmung wurde entfernt. Deine Eingaben bleiben hier sichtbar." }
        guard latest.issue == nil, (try? latest.status()) == .open else {
            return "Diese Abstimmung ist geschlossen oder mit dieser Appversion nicht bearbeitbar."
        }
        if let content = try? latest.filmContent() {
            let events = nights.events(for: latest.groupId).filter { $0.id == content.eventID }
            guard !filmTargetWasRetired, events.count == 1, let event = events.first,
                  (try? MovieNightFilmPollEventEligibility.validate(latest, event: event,
                    actorID: openingAuthority.actorID ?? latest.creatorID, creating: false)) != nil,
                  nights.completionPermits.isEmpty else {
                return "Der Zielabend ist nicht mehr für Änderungen verfügbar. Die Abstimmung bleibt lesbar."
            }
            do {
                if try nights.planningIsBlocked?(latest.groupId, event.id) == true {
                    return "Für diesen Abend läuft bereits ein Abschluss. Die Abstimmung bleibt lesbar."
                }
            } catch { return "Der Abschlussstand ist nicht sicher lesbar. Änderungen bleiben vorerst gesperrt." }
        }
        return nil
    }
    var canEdit: Bool { availabilityIssue == nil && !isSaving && !isComplete && submission == nil }
    var textIssue: String? {
        do { try MovieNightPoll.validateText(title: title, note: effectiveNote); return nil }
        catch { return error.localizedDescription }
    }
    var canSave: Bool {
        isCurrent && !permissionWasDenied && !isSaving && !isComplete && (needsStorageRetry
            || (canEdit && !requiresReview && hasChanges && textIssue == nil))
    }
    var canCancel: Bool { canEdit && !requiresReview }
    private var effectiveNote: String? {
        if note == (baseline.note ?? "") { return baseline.note }
        return note.isEmpty ? nil : note
    }

    func setTitle(_ value: String) { guard canEdit else { return }; title = value; message = nil }
    func setNote(_ value: String) { guard canEdit else { return }; note = value; message = nil }

    /// The user has seen the latest values first; local text is retained for review.
    func reviewLatest() {
        guard canEdit, requiresReview, let latest else { return }
        baseline = latest
        requiresReview = false
        message = "Der gezeigte aktuelle Stand ist jetzt die Ausgangslage. Deine Texte bleiben erhalten. Prüfe sie und speichere erneut."
    }

    func save(cancel: Bool = false) async {
        guard (cancel ? canCancel : canSave) else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let command: MovieNightPollCommand
            if let submission { command = submission }
            else if cancel { command = try .cancel(baseline: baseline, now: now()) }
            else { command = try .updateInformation(baseline: baseline, title: title, note: effectiveNote, now: now()) }
            submission = command
            let authority = makeAuthority()
            guard isCurrent, authority.context == openingAuthority.context,
                  authority.profileActivationID == openingAuthority.profileActivationID,
                  authority.actorID == openingAuthority.actorID else {
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            let result = await perform(command, authority)
            guard isCurrent, !Task.isCancelled else {
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            outcome = result
            message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync: isComplete = true
            case .unchanged: submission = nil
            case .storageFailure:
                message = "\(result.message) Die Texte bleiben erhalten. Speicherung prüfen verwendet denselben Auftrag; Schließen nimmt bereits gespeicherte Arbeit nicht zurück."
            case .conflict: submission = nil; requiresReview = true
            case .permissionDenied: submission = nil; permissionWasDenied = true
            case .invalidContext: submission = nil
            }
        } catch { message = error.localizedDescription }
    }
}
