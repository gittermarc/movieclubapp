import Foundation

extension MovieNightPollBallotModel {
    /// A bound claim can be resumed even though its ballot is closed.
    /// A failed answer write must first be reconciled in the answer editor.
    var canEnterDecision: Bool {
        guard isCurrent, !isSaving, !needsStorageRetry, submission == nil,
              outcome != .permissionDenied, outcome != .invalidContext,
              let poll = currentPoll, poll.creatorID == authority?.actorID,
              poll.issue == nil, !hasBlockedSource else { return false }
        switch try? poll.status() {
        case .open: return !requiresReview && currentIssue == nil && savedComparison?.evaluation != nil
        case .claimed: return (try? poll.finalizationPlan())?.actorID == authority?.actorID
        default: return false
        }
    }
}

/// A one-use request tied to the exact editor, displayed question and draft.
/// Only the explicit discard path is allowed to drop a local edit.
@MainActor
final class MovieNightPollDecisionRequest {
    nonisolated enum Choice: Equatable, Sendable { case unchanged, save, discard, keep }
    let id = UUID()
    let needsDecision: Bool
    private let answers: MovieNightPollBallotModel
    private let poll: MovieNightPoll
    private let baseline: MovieNightPollBallot?
    private let draft: [UUID: MovieNightPollDecision]
    private var consumed = false

    init?(_ answers: MovieNightPollBallotModel) {
        guard answers.canEnterDecision, let live = answers.currentPoll else { return nil }
        self.answers = answers
        poll = live
        baseline = answers.ballotBaseline
        draft = answers.answers
        needsDecision = answers.hasChanges
    }

    func resolve(_ choice: Choice, movies: MovieStore) async -> MovieNightPollFinalizationModel? {
        guard !consumed else { return nil }
        consumed = true
        guard choice != .keep, matchesEditor, answers.ballotBaseline == baseline,
              answers.hasChanges == needsDecision else { return nil }
        switch choice {
        case .keep: return nil
        case .unchanged: guard !needsDecision else { return nil }
        case .discard: guard needsDecision else { return nil }
        case .save:
            guard needsDecision, answers.canSave, let result = await answers.save(),
                  matchesEditor, answers.outcome == result, !answers.isProtected,
                  !answers.requiresReview, answers.submission == nil else { return nil }
            switch result {
            case .confirmed(let id), .acceptedPendingSync(let id):
                guard let accepted = answers.ballotBaseline, accepted.revision == id,
                      answers.snapshot?.own == [accepted] else { return nil }
            default: return nil
            }
        }

        // A new authority and a new read belong to the comparison. Never
        // substitute the old authority when the live factory denies access.
        guard let fresh = answers.makeAuthority(), fresh.isCurrent,
              fresh.context == answers.authority?.context,
              fresh.storeRevision == answers.authority?.storeRevision,
              fresh.profileActivationID == answers.authority?.profileActivationID,
              fresh.actorID == poll.creatorID, matchesEditor,
              let current = answers.currentPoll else { return nil }
        let decision = MovieNightPollFinalizationModel(poll: current, authority: fresh,
            movies: movies, nights: answers.nights, users: answers.users,
            makeAuthority: answers.makeAuthority, now: answers.now)
        guard decision.isCurrent,
              decision.submission != nil || decision.comparison?.evaluation != nil else { return nil }
        if choice == .discard { answers.discardLocalChanges() }
        return decision
    }

    private var matchesEditor: Bool {
        !Task.isCancelled && answers.canEnterDecision &&
            answers.currentPoll == poll && answers.answers == draft
    }
}
