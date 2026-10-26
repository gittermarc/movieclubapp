import Combine
import Foundation

/// A transient own-answer session. Durable acceptance belongs exclusively to
/// performPoll; neither a transport error nor a new snapshot replaces input.
@MainActor
final class MovieNightPollBallotModel: ObservableObject {
    let id = UUID()
    let authority: MovieNightPlanningAuthority?
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let nights: MovieNightStore
    let users: UserStore
    let now: @MainActor () -> Date
    @Published private(set) var pollBaseline: MovieNightPoll
    @Published private(set) var ballotBaseline: MovieNightPollBallot?
    @Published private(set) var answers: [UUID: MovieNightPollDecision] = [:]
    @Published private(set) var requiresReview = false
    @Published private(set) var isSaving = false
    @Published private(set) var message: String?
    @Published private(set) var outcome: MovieNightPollOutcome?
    private(set) var submission: MovieNightPollCommand?
    private var observations: [AnyCancellable] = []

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority?,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         nights: MovieNightStore, users: UserStore, now: @escaping @MainActor () -> Date = { Date() }) {
        pollBaseline = poll
        self.authority = authority
        self.makeAuthority = makeAuthority
        self.nights = nights
        self.users = users
        self.now = now
        let original = Self.ownBallots(poll: poll, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [])
        ballotBaseline = original.count == 1 ? original.first : nil
        if let ballot = ballotBaseline, let content = try? ballot.dateContent(for: poll) {
            answers = Dictionary(uniqueKeysWithValues: content.answers.map { ($0.optionID, $0.decision) })
        }
        requiresReview = original.count > 1 || (ballotBaseline != nil && (try? ballotBaseline?.dateContent(for: poll)) == nil)
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let current = (groups[self.pollBaseline.groupId] ?? []).filter { $0.id == self.pollBaseline.id }
            if current.count != 1 || (try? current.first?.acceptsBallotBaseline(self.pollBaseline)) != true {
                self.requiresReview = true
            }
        })
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let own = Self.ownBallots(poll: self.pollBaseline, memberID: self.authority?.actorID,
                ballots: groups[self.pollBaseline.groupId] ?? [])
            if own.count > 1 || own.first != self.ballotBaseline { self.requiresReview = true }
        })
        for publisher in [nights.objectWillChange, users.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    var currentPoll: MovieNightPoll? {
        let values = (nights.pollsByGroup[pollBaseline.groupId] ?? []).filter { $0.id == pollBaseline.id }
        return values.count == 1 ? values.first : nil
    }

    var isCurrent: Bool { authority?.isCurrent == true && users.currentGroupId == pollBaseline.groupId }
    var hasChanges: Bool { answers != baselineAnswers }
    var needsStorageRetry: Bool {
        guard submission != nil, let outcome else { return false }
        if case .storageFailure = outcome { return true }
        return false
    }
    var isProtected: Bool { isSaving || hasChanges || needsStorageRetry }
    var canEdit: Bool { isCurrent && !isSaving && !needsStorageRetry && isReadableAndOpen }
    var canSave: Bool { isCurrent && !isSaving && (needsStorageRetry || (hasChanges && !requiresReview && isReadableAndOpen)) }

    var currentIssue: String? {
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang hat sich geändert. Öffne die Abstimmung erneut. Deine Eingaben bleiben hier sichtbar." }
        if let outcome {
            switch outcome {
            case .permissionDenied, .invalidContext:
                return "\(outcome.message) Schließe die Ansicht und öffne die Aktion nach erneuter Zugangsprüfung."
            default: break
            }
        }
        guard let currentPoll else { return "Diese Abstimmung ist nicht mehr verfügbar. Deine Eingaben bleiben hier sichtbar." }
        do {
            try currentPoll.validate()
            guard try currentPoll.status() == .open else { return "Diese Abstimmung ist beendet. Antworten können nicht mehr geändert werden." }
        } catch { return error.localizedDescription }
        if let issue = nights.pollStoredIssues.first(where: { $0.blocks(groupID: pollBaseline.groupId, pollID: pollBaseline.id) }) {
            _ = issue
            return MovieNightPollError.unreadable.localizedDescription
        }
        let own = Self.ownBallots(poll: currentPoll, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[pollBaseline.groupId] ?? [])
        if own.count > 1 || own.contains(where: { (try? $0.dateContent(for: currentPoll)) == nil }) {
            return "Deine gespeicherte Antwort ist mehrdeutig oder nicht lesbar. Sie bleibt erhalten und kann hier nicht überschrieben werden."
        }
        return nil
    }

    private var isReadableAndOpen: Bool { currentIssue == nil }
    private var baselineAnswers: [UUID: MovieNightPollDecision] {
        guard let ballotBaseline, let content = try? ballotBaseline.dateContent(for: pollBaseline) else { return [:] }
        return Dictionary(uniqueKeysWithValues: content.answers.map { ($0.optionID, $0.decision) })
    }

    func set(_ decision: MovieNightPollDecision?, for optionID: UUID) {
        guard canEdit, (try? pollBaseline.dateContent().options.contains { $0.id == optionID }) == true else { return }
        answers[optionID] = decision
        outcome = nil
        message = nil
    }

    /// Review is an explicit baseline replacement. Local choices are retained,
    /// never unioned with the other device's complete answer set.
    func reviewLatest() {
        guard isCurrent, !isSaving, !needsStorageRetry, let latest = currentPoll,
              currentIssue == nil, (try? latest.acceptsBallotBaseline(pollBaseline)) == true else { return }
        let own = Self.ownBallots(poll: latest, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[latest.groupId] ?? [])
        guard own.count <= 1 else { return }
        pollBaseline = latest
        ballotBaseline = own.first
        requiresReview = false
        submission = nil
        outcome = nil
        message = "Der angezeigte aktuelle Antwortstand ist jetzt die Ausgangslage. Deine Eingaben bleiben erhalten. Prüfe sie und speichere ausdrücklich erneut."
    }

    func discardLocalChanges() {
        guard !isSaving else { return }
        answers = baselineAnswers
        submission = nil
        outcome = nil
        message = nil
    }

    func save() async -> MovieNightPollOutcome? {
        guard canSave, let memberID = authority?.actorID else { return nil }
        isSaving = true
        defer { isSaving = false }
        do {
            let command = try submission ?? MovieNightPollCommand.answer(poll: pollBaseline,
                baseline: ballotBaseline, memberID: memberID,
                answers: answers.map { .init(optionID: $0.key, decision: $0.value) }, now: now())
            submission = command
            guard isCurrent, let writeAuthority = makeAuthority(), writeAuthority.isCurrent,
                  writeAuthority.context == authority?.context,
                  writeAuthority.profileActivationID == authority?.profileActivationID,
                  writeAuthority.actorID == memberID else {
                submission = nil
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return .invalidContext
            }
            let result = await nights.performPoll(command, authority: writeAuthority, now: now())
            guard isCurrent, !Task.isCancelled else { return nil }
            outcome = result
            message = result.message
            switch result {
            case .confirmed, .acceptedPendingSync:
                let own = Self.ownBallots(poll: pollBaseline, memberID: memberID,
                    ballots: nights.pollBallotsByGroup[pollBaseline.groupId] ?? [])
                // The receipt, not whatever a newer snapshot happens to show,
                // is the only baseline accepted by this operation.
                let accepted = nights.pollRecords.first {
                    $0.groupID == command.groupID && $0.id == command.id && $0.actorID == memberID
                }?.ballot
                ballotBaseline = accepted
                requiresReview = accepted == nil || own.count != 1 || own.first != accepted
                if let currentPoll, (try? currentPoll.acceptsBallotBaseline(pollBaseline)) == true {
                    pollBaseline = currentPoll
                } else { requiresReview = true }
                submission = nil
            case .unchanged:
                submission = nil
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Speicherung prüfen verwendet denselben Auftrag."
            case .conflict:
                submission = nil
                requiresReview = true
            case .permissionDenied, .invalidContext:
                submission = nil
            }
            return result
        } catch {
            message = error.localizedDescription
            submission = nil
            return nil
        }
    }

    private static func ownBallots(poll: MovieNightPoll, memberID: UUID?, ballots: [MovieNightPollBallot]) -> [MovieNightPollBallot] {
        guard let memberID else { return [] }
        return ballots.filter { $0.groupId == poll.groupId && $0.pollID == poll.id && $0.memberID == memberID }
    }
}
