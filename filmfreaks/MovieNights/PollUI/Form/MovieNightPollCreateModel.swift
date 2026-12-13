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
    private let initialTimeZoneID: String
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
         planningTimeZoneID: String = TimeZone.current.identifier,
         now: @escaping @MainActor () -> Date = { Date() },
         perform: (@MainActor (MovieNightPollCommand, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) {
        openingAuthority = authority
        self.nights = nights
        self.makeAuthority = makeAuthority
        self.now = now
        self.perform = perform ?? { command, authority in await nights.performPoll(command, authority: authority, now: now()) }
        initialTimeZoneID = planningTimeZoneID
        draft = MovieNightPollCreateDraft(planningTimeZoneID: planningTimeZoneID)
    }

    var isCurrent: Bool { openingAuthority.isCurrent }
    var needsStorageRetry: Bool { submission != nil && !isComplete }
    var hasChanges: Bool {
        !isComplete && (!draft.title.isEmpty || !draft.note.isEmpty || draft.planningTimeZoneID != initialTimeZoneID || draft.options.count != 2
            || draft.options.contains { !$0.dateText.isEmpty || !$0.timeText.isEmpty || $0.occurrence != nil })
    }
    var protectsDismissal: Bool { isSaving || hasChanges || needsStorageRetry }
    var canEdit: Bool { isCurrent && !isSaving && !isComplete && submission == nil && !isConflicted && !permissionWasDenied }
    var validationMessage: String? {
        do { _ = try command(operationID: UUID()); return nil }
        catch { return error.localizedDescription }
    }
    var canSave: Bool {
        isCurrent && !isSaving && !isComplete && !isConflicted && !permissionWasDenied
            && (needsStorageRetry || validationMessage == nil)
    }

    func edit(_ body: (inout MovieNightPollCreateDraft) -> Void) {
        guard canEdit else { return }
        body(&draft)
        message = nil
        outcome = nil
    }

    private func command(operationID: UUID) throws -> MovieNightPollCommand {
        guard let creatorID = openingAuthority.actorID, let groupID = openingAuthority.context.groupId,
              !groupID.isEmpty else { throw MovieNightPollError.invalidContext }
        return try draft.command(groupID: groupID, creatorID: creatorID,
            operationID: operationID, pollID: pollID, resultEventID: resultEventID,
            contentRevision: contentRevision, now: now())
    }

    func save() async {
        guard canSave else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let command = try submission ?? self.command(operationID: UUID())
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
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Mit Speicherung prüfen wird derselbe Auftrag geprüft. Schließen nimmt möglicherweise bereits gespeicherte Arbeit nicht zurück."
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
