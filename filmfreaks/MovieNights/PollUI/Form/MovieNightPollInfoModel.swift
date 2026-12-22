import Combine
import Foundation

@MainActor
final class MovieNightPollInfoModel: ObservableObject {
    let id = UUID()
    let openingAuthority: MovieNightPlanningAuthority
    let nights: MovieNightStore
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let now: @MainActor () -> Date
    let perform: @MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    @Published private(set) var baseline: MovieNightPoll
    @Published private(set) var invitation: MovieNightPollInvitationInput
    @Published private(set) var isEditingInvitation = false
    @Published private(set) var requiresReview = false
    @Published private(set) var isSaving = false
    @Published private(set) var isComplete = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var permissionWasDenied = false
    @Published private(set) var filmTargetWasRetired = false
    private(set) var submission: MovieNightPollCommand?
    private let openedForEditing: Bool
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        baseline = poll
        invitation = .init(title: poll.title, note: poll.note ?? "")
        openedForEditing = poll.issue == nil && (try? poll.status()) == .open
        openingAuthority = authority
        self.nights = nights
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { command, authority in await nights.performPoll(command, authority: authority, now: now()) }
        requiresReview = latest != poll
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

    var title: String { invitation.title ?? "" }
    var note: String { invitation.note }
    var effectiveInvitation: MovieNightPollInvitation {
        invitation.effective(suggestion: nil, originalNote: baseline.note)
    }
    var isCurrent: Bool { openingAuthority.isCurrent && openingAuthority.context.groupId == baseline.groupId }
    var latest: MovieNightPoll? {
        let values = (nights.pollsByGroup[baseline.groupId] ?? []).filter { $0.id == baseline.id }
        return values.count == 1 ? values.first : nil
    }
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var hasChanges: Bool { !isComplete && (title != baseline.title || note != (baseline.note ?? "")) }
    var protectsDismissal: Bool { isEditingInvitation || isSaving || hasChanges || needsStorageRetry }
    var availabilityIssue: String? {
        guard !permissionWasDenied else { return "Der Schreibzugang wurde abgelehnt. Öffne die Abstimmung nach Klärung der Gruppenrechte erneut. Deine Texte bleiben hier erhalten." }
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang wurde geändert. Schließe das Formular und öffne die ursprüngliche Abstimmung erneut." }
        guard openingAuthority.actorID == baseline.creatorID else { return "Nur der Ersteller kann diese Abstimmung ändern oder abbrechen." }
        guard let latest else { return "Die Abstimmung wurde entfernt. Deine Eingaben bleiben hier sichtbar." }
        guard openedForEditing, latest.groupId == baseline.groupId, latest.creatorID == baseline.creatorID,
              !nights.pollStoredIssues.contains(where: { $0.blocks(groupID: latest.groupId, pollID: latest.id) }),
              latest.issue == nil, (try? latest.status()) == .open else {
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
    var canEditInvitation: Bool { !isSaving && !isComplete && submission == nil && availabilityIssue == nil }
    var canEdit: Bool { !isEditingInvitation && canEditInvitation }
    var textIssue: String? { effectiveInvitation.issue }
    var canSave: Bool {
        isCurrent && !isEditingInvitation && !permissionWasDenied && !isSaving && !isComplete && (needsStorageRetry
            || (canEdit && !requiresReview && hasChanges && textIssue == nil))
    }
    var canCancel: Bool { canEdit && !requiresReview }

    func setInvitationEditing(_ editing: Bool) {
        guard !editing || canEditInvitation else { return }
        isEditingInvitation = editing
    }

    func applyInvitation(_ input: MovieNightPollInvitationInput) -> Bool {
        guard isEditingInvitation, canEditInvitation, input.title != nil,
              input.effective(suggestion: nil, originalNote: baseline.note).issue == nil else { return false }
        invitation = input
        message = nil
        return true
    }

    /// The user has seen the latest values first; local text is retained for review.
    func reviewLatest() {
        guard canEdit, requiresReview, let latest else { return }
        baseline = latest
        requiresReview = false
        message = "Der gezeigte aktuelle Stand ist jetzt die Ausgangslage. Deine Texte bleiben erhalten. Prüfe sie und speichere erneut."
    }

    func save(cancel: Bool = false) async {
        guard !Task.isCancelled, (cancel ? canCancel : canSave) else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let command: MovieNightPollCommand
            if let submission { command = submission }
            else if cancel { command = try .cancel(baseline: baseline, now: now()) }
            else {
                let text = effectiveInvitation
                command = try .updateInformation(baseline: baseline, title: text.title, note: text.note, now: now())
            }
            guard let authority = makeAuthority(), isCurrent, authority.isCurrent, authority.context == openingAuthority.context,
                  authority.storeRevision == openingAuthority.storeRevision,
                  authority.profileActivationID == openingAuthority.profileActivationID,
                  authority.actorID == openingAuthority.actorID else {
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            submission = command
            let result = await perform(command, authority)
            guard isCurrent, authority.contextIsCurrent, !Task.isCancelled else {
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            // A conflict can retire the submitted source lease. A success still
            // needs both the original and the submitted authority to be live.
            if !authority.isCurrent {
                guard case .conflict = result else {
                    message = MovieNightPollOutcome.invalidContext.message
                    return
                }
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
