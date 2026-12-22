import Combine
import Foundation

/// A transient editor. Domain persistence and idempotence remain in the store.
@MainActor
final class MovieNightPollCreateModel: ObservableObject {
    let openingAuthority: MovieNightPlanningAuthority
    let nights: MovieNightStore
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority
    let now: @MainActor () -> Date
    let perform: @MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome
    let pollID = UUID()
    var id: UUID { pollID }
    let resultEventID = UUID()
    private let contentRevision = UUID()
    let planningZone: TimeZone
    @Published var month: MovieNightPollDay
    @Published var timeSession: MovieNightPollTimeSession?
    @Published var correction: MovieNightPollTimeSession?
    @Published private(set) var draft: MovieNightPollCreateDraft
    @Published private(set) var isReviewing = false
    @Published private(set) var isEditingInvitation = false
    @Published private(set) var isSaving = false
    @Published private(set) var isComplete = false
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var message: String?
    @Published private(set) var isConflicted = false
    @Published private(set) var permissionWasDenied = false
    private var didOpenPoll = false
    private(set) var submission: MovieNightPollCommand?

    init(authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         planningTimeZoneID: String = MovieNightPollLocalTime.defaultZoneID,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        openingAuthority = authority
        self.nights = nights
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { command, authority in
            // A retry can already have an on-disk receipt. Check the original request first,
            // then use the live editor clock for any actual publication at the write boundary.
            await nights.performPoll(command, authority: authority, now: command.requestedAt, publicationClock: now)
        }
        let zone = TimeZone(identifier: planningTimeZoneID) ?? .gmt
        planningZone = zone
        month = MovieNightPollDay(date: now(), zone: zone)
        draft = MovieNightPollCreateDraft(planningTimeZoneID: planningTimeZoneID)
    }

    var isCurrent: Bool { openingAuthority.isCurrent }
    var needsStorageRetry: Bool {
        guard submission != nil, !isComplete, !isConflicted, !permissionWasDenied else { return false }
        switch outcome {
        case .storageFailure?, .invalidContext?: return true
        default: return false
        }
    }
    var today: MovieNightPollDay { MovieNightPollDay(date: now(), zone: planningZone) }
    var hasChanges: Bool { !isComplete && draft.hasChanges }
    var blocksHandoff: Bool { isSaving || timeSession != nil || isEditingInvitation }
    var protectsDismissal: Bool { blocksHandoff || hasChanges || needsStorageRetry }
    var canEditCalendar: Bool { canEdit && !isReviewing && !isEditingInvitation }
    var canReview: Bool { canEditCalendar && timeSession == nil && draft.hasChanges && validationMessage == nil }
    var canEdit: Bool { isCurrent && !isSaving && !isComplete && submission == nil && !isConflicted && !permissionWasDenied }
    var validationMessage: String? {
        guard draft.hasChanges else { return nil }
        guard openingAuthority.actorID != nil, openingAuthority.context.groupId?.isEmpty == false else {
            return MovieNightPollError.invalidContext.localizedDescription
        }
        do { _ = try draft.validatedContent(revision: contentRevision, at: now()); return nil }
        catch { return error.localizedDescription }
    }
    var canSave: Bool {
        isReviewing && !blocksHandoff && isCurrent && !isComplete && !isConflicted && !permissionWasDenied
            && (needsStorageRetry || (submission == nil && draft.hasChanges && validationMessage == nil))
    }

    func edit(_ body: (inout MovieNightPollCreateDraft) -> Void) {
        guard canEditCalendar, timeSession == nil else { return }
        var next = draft
        body(&next)
        correction = nil
        draft = next
        message = nil
        outcome = nil
    }

    func beginReview() {
        guard canEditCalendar, timeSession == nil, draft.hasChanges else { return }
        if let issue = validationMessage {
            message = issue
            return
        }
        message = nil
        isReviewing = true
    }

    func changeDates() {
        guard isReviewing, canEdit, !blocksHandoff else { return }
        isReviewing = false
    }

    func setInvitationEditing(_ editing: Bool) {
        guard !editing || (isReviewing && canEdit && !blocksHandoff) else { return }
        isEditingInvitation = editing
    }

    func applyInvitation(_ input: MovieNightPollInvitationInput) -> Bool {
        guard isReviewing, canEdit, isEditingInvitation,
              input.effective(suggestion: draft.suggestedTitle).issue == nil else { return false }
        draft.invitation = input
        message = nil
        return true
    }

    func reportFailure(_ description: String) {
        message = description
    }

    private func command(operationID: UUID) throws -> MovieNightPollCommand {
        guard let creatorID = openingAuthority.actorID, let groupID = openingAuthority.context.groupId,
              !groupID.isEmpty else { throw MovieNightPollError.invalidContext }
        return try draft.command(groupID: groupID, creatorID: creatorID,
            operationID: operationID, pollID: pollID, resultEventID: resultEventID,
            contentRevision: contentRevision, now: now())
    }

    func save() async {
        guard isReviewing, !blocksHandoff, (submission == nil && draft.hasChanges) || needsStorageRetry,
              isCurrent, !isComplete, !isConflicted, !permissionWasDenied,
              !Task.isCancelled else { return }
        if !needsStorageRetry, let issue = validationMessage {
            message = issue
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let command = try submission ?? self.command(operationID: UUID())
            let authority = makeAuthority()
            guard isCurrent, authority.isCurrent, authority.context == openingAuthority.context,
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
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            outcome = result
            message = result.message
            switch result {
            case .confirmed(let id), .acceptedPendingSync(let id):
                guard authority.isCurrent, id == command.id else {
                    outcome = .invalidContext
                    message = "Die Annahme lässt sich nicht sicher zuordnen. Prüfe die Abstimmungsübersicht."
                    isConflicted = true
                    return
                }
                isComplete = true
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Mit Speicherung prüfen wird derselbe Auftrag geprüft. Schließen nimmt möglicherweise bereits gespeicherte Arbeit nicht zurück."
            case .conflict(let reason) where reason == MovieNightDatePollContent.expiredMessage:
                // The disk transaction found no receipt and refused a new publication.
                // Keep all input, allowing correction without retrying an expired command.
                submission = nil
            case .conflict:
                isConflicted = true
                message = "\(result.message) Prüfe nach dem Schließen die Abstimmungsliste. Es wird keine zweite Abstimmung angelegt."
            case .unchanged: submission = nil
            case .permissionDenied: permissionWasDenied = true
            case .invalidContext: break
            }
        } catch { message = error.localizedDescription }
    }

    /// The write result identifies the operation. Only its original receipt and
    /// the unique, readable projection of our reserved poll can open a detail.
    func takePublishedPoll() -> MovieNightPoll? {
        guard isComplete, !isSaving, !didOpenPoll, isCurrent, !Task.isCancelled,
              let group = openingAuthority.context.groupId, let actor = openingAuthority.actorID,
              let submission, let command = try? submission.canonicalized(), command.createsPoll,
              command.groupID == group, command.pollID == pollID,
              let polls = nights.pollsByGroup[group] else { return nil }
        let matches = polls.filter { $0.id == pollID }
        guard matches.count == 1, let poll = matches.first, poll == command.targetPoll,
              poll.groupId == group, poll.creatorID == actor, poll.resultEventID == resultEventID,
              poll.issue == nil,
              !nights.pollStoredIssues.contains(where: { $0.blocks(groupID: group, pollID: pollID) }),
              nights.pollRecords.contains(where: {
                  $0.command == command && $0.poll == poll && $0.actorID == actor && $0.sourceRemoved != true
                      && $0.activationID == openingAuthority.context.activationID
                      && $0.profileActivationID == openingAuthority.profileActivationID
              }) else { return nil }
        didOpenPoll = true
        return poll
    }
}
