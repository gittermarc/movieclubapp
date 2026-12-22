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
    private let resultEventID = UUID()
    private let contentRevision = UUID()
    let planningZone: TimeZone
    @Published var month: MovieNightPollDay
    @Published var timeSession: MovieNightPollTimeSession?
    @Published var correction: MovieNightPollTimeSession?
    @Published private(set) var draft: MovieNightPollCreateDraft
    @Published private(set) var isSaving = false
    @Published private(set) var isComplete = false
    @Published private(set) var outcome: MovieNightPollOutcome?
    @Published private(set) var message: String?
    @Published private(set) var isConflicted = false
    @Published private(set) var permissionWasDenied = false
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
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var today: MovieNightPollDay { MovieNightPollDay(date: now(), zone: planningZone) }
    var hasChanges: Bool { !isComplete && draft.hasChanges }
    var protectsDismissal: Bool { isSaving || hasChanges || needsStorageRetry || timeSession != nil }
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
        timeSession == nil && isCurrent && !isSaving && !isComplete && !isConflicted && !permissionWasDenied
            && (needsStorageRetry || (draft.hasChanges && validationMessage == nil))
    }

    func edit(_ body: (inout MovieNightPollCreateDraft) -> Void) {
        guard canEdit, timeSession == nil else { return }
        var next = draft
        body(&next)
        correction = nil
        draft = next
        message = nil
        outcome = nil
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
        guard draft.hasChanges || needsStorageRetry, timeSession == nil, isCurrent, !isSaving, !isComplete, !isConflicted, !permissionWasDenied,
              !Task.isCancelled else { return }
        if !needsStorageRetry, let issue = validationMessage {
            message = issue
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let command = try submission ?? self.command(operationID: UUID())
            submission = command
            let authority = makeAuthority()
            guard isCurrent, authority.isCurrent, authority.context == openingAuthority.context,
                  authority.storeRevision == openingAuthority.storeRevision,
                  authority.profileActivationID == openingAuthority.profileActivationID,
                  authority.actorID == openingAuthority.actorID else {
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            let result = await perform(command, authority)
            guard isCurrent, authority.contextIsCurrent, !Task.isCancelled else {
                message = MovieNightPollOutcome.invalidContext.message
                return
            }
            outcome = result
            message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync: isComplete = true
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
}
