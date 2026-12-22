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
    private let options: [MovieNightPollDateOption]
    private var baselineAnswers: [UUID: MovieNightPollDecision] = [:]
    private var bulkIDs: [UUID] = []
    private var cachedTimes: (content: MovieNightDatePollContent, zone: TimeZone, times: MovieNightPollTimes)?
    private var cachedSnapshot: MovieNightPollBallotSnapshot?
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
        options = (try? poll.dateContent().options) ?? []
        let original = Self.ownBallots(poll: poll, memberID: authority?.actorID,
            ballots: nights.pollBallotsByGroup[poll.groupId] ?? [])
        ballotBaseline = original.count == 1 ? original.first : nil
        let saved = Self.decisions(for: ballotBaseline, poll: poll)
        baselineAnswers = saved ?? [:]
        answers = baselineAnswers
        requiresReview = original.count > 1 || saved == nil
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let current = (groups[self.pollBaseline.groupId] ?? []).filter { $0.id == self.pollBaseline.id }
            if current.count != 1 || (try? current.first?.acceptsBallotBaseline(self.pollBaseline)) != true {
                self.invalidateBaseline()
            }
        })
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.isSaving else { return }
            let own = Self.ownBallots(poll: self.pollBaseline, memberID: self.authority?.actorID,
                ballots: groups[self.pollBaseline.groupId] ?? [])
            if own.count > 1 || own.first != self.ballotBaseline { self.invalidateBaseline() }
        })
        for publisher in [nights.objectWillChange, users.objectWillChange] {
            observations.append(publisher.sink { [weak self] _ in self?.objectWillChange.send() })
        }
    }

    /// The cache is never a write authority. It is keyed only by the live
    /// question, its stored ballots and this group's current membership.
    var snapshot: MovieNightPollBallotSnapshot? {
        guard let poll = currentPoll, users.currentGroupId == poll.groupId,
              nights.activeContext?.groupId == poll.groupId else { return nil }
        let ballots = (nights.pollBallotsByGroup[poll.groupId] ?? []).filter {
            $0.groupId == poll.groupId && $0.pollID == poll.id
        }
        let input = MovieNightPollBallotSnapshot.Input(poll: poll, ballots: ballots,
            members: users.users, ownID: authority?.actorID)
        if cachedSnapshot?.input != input {
            cachedSnapshot = MovieNightPollBallotSnapshot(input: input, baseline: pollBaseline)
        }
        return cachedSnapshot
    }

    func answerTimes(for content: MovieNightDatePollContent, in zone: TimeZone) -> MovieNightPollTimes {
        if let cachedTimes, cachedTimes.content == content, cachedTimes.zone == zone { return cachedTimes.times }
        let times = MovieNightPollTimes(content: content, deviceTimeZone: zone)
        cachedTimes = (content, zone, times)
        return times
    }

    var savedComparison: MovieNightPollComparison? { snapshot?.comparison }
    var hasChanges: Bool { answers != baselineAnswers }
    var needsStorageRetry: Bool {
        guard submission != nil, let outcome else { return false }
        if case .storageFailure = outcome { return true }
        return false
    }
    var isProtected: Bool { isSaving || hasChanges || needsStorageRetry }
    var canEdit: Bool { !isSaving && submission == nil && isReadableAndOpen }
    var canSave: Bool {
        guard !isSaving, isCurrent else { return false }
        if submission != nil { return needsStorageRetry }
        return hasChanges && !requiresReview && isReadableAndOpen
    }

    var canReviewLatest: Bool { requiresReview && canEdit }

    private var isReadableAndOpen: Bool { currentIssue == nil }

    private func invalidateBaseline() {
        bulkIDs.removeAll()
        requiresReview = true
    }

    var futureProgress: (answered: Int, total: Int) {
        let instant = now()
        let upcoming = options.filter { $0.startDate > instant }
        return (upcoming.filter { answers[$0.id] != nil }.count, upcoming.count)
    }

    private var openDates: [UUID] {
        let instant = now()
        return options.filter { $0.startDate > instant && answers[$0.id] == nil }.map(\.id)
    }

    var canAcceptOpenDates: Bool { !requiresReview && canEdit && openDates.count > 1 }
    var canUndoOpenDates: Bool {
        !bulkIDs.isEmpty && !requiresReview && canEdit && bulkIDs.allSatisfy { answers[$0] == .yes }
    }

    @discardableResult
    func set(_ decision: MovieNightPollDecision?, for optionID: UUID) -> Bool {
        guard canEdit, options.contains(where: { $0.id == optionID }) else { return false }
        return set(decision, options: [optionID], remember: false)
    }

    @discardableResult
    func acceptOpenDates() -> Bool {
        guard !requiresReview, canEdit else { return false }
        let ids = openDates
        guard ids.count > 1 else { return false }
        return set(.yes, options: ids, remember: true)
    }

    @discardableResult
    func undoOpenDates() -> Bool {
        guard canUndoOpenDates else { return false }
        return set(nil, options: bulkIDs, remember: false)
    }

    /// Publish once per actual change. Only options that were open before
    /// this exact bulk action can be returned to open by its undo.
    private func set(_ decision: MovieNightPollDecision?, options ids: [UUID], remember: Bool) -> Bool {
        var next = answers
        for id in ids { next[id] = decision }
        guard next != answers else { return false }
        bulkIDs = remember ? ids : []
        answers = next
        outcome = nil
        message = nil
        return true
    }

    /// Review is an explicit baseline replacement. Local choices are retained,
    /// never unioned with the other device's complete answer set.
    func reviewLatest() {
        guard canReviewLatest, let snapshot, snapshot.own.count <= 1,
              let latest = Self.decisions(for: snapshot.own.first, poll: snapshot.input.poll) else { return }
        bulkIDs.removeAll()
        baselineAnswers = latest
        pollBaseline = snapshot.input.poll
        ballotBaseline = snapshot.own.first
        requiresReview = false
        submission = nil
        outcome = nil
        message = "Der angezeigte aktuelle Antwortstand ist jetzt die Ausgangslage. Deine Eingaben bleiben erhalten. Prüfe sie und speichere ausdrücklich erneut."
    }

    func discardLocalChanges() {
        guard !isSaving else { return }
        bulkIDs.removeAll()
        answers = baselineAnswers
        submission = nil
        if outcome == .permissionDenied || outcome == .invalidContext { return }
        outcome = nil
        message = nil
    }

    func save() async -> MovieNightPollOutcome? {
        guard canSave, let memberID = authority?.actorID, !Task.isCancelled else { return nil }
        bulkIDs.removeAll()
        isSaving = true
        defer { isSaving = false }
        do {
            let command = try submission ?? MovieNightPollCommand.answer(poll: pollBaseline,
                baseline: ballotBaseline, memberID: memberID,
                answers: answers.map { .init(optionID: $0.key, decision: $0.value) }, now: now())
            guard let writeAuthority = makeAuthority(), isCurrent, writeAuthority.isCurrent,
                  writeAuthority.context == authority?.context,
                  writeAuthority.storeRevision == authority?.storeRevision,
                  writeAuthority.profileActivationID == authority?.profileActivationID,
                  writeAuthority.actorID == memberID else {
                submission = nil
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return .invalidContext
            }
            submission = command
            let result = await nights.performPoll(command, authority: writeAuthority, now: now())
            guard isCurrent, writeAuthority.contextIsCurrent, !Task.isCancelled else {
                submission = nil
                outcome = .invalidContext
                message = MovieNightPollOutcome.invalidContext.message
                return nil
            }
            if !writeAuthority.isCurrent {
                // A stale ballot source can retire the write lease and report
                // a conflict while the original editor is still authorized.
                guard case .conflict = result else {
                    submission = nil
                    outcome = .invalidContext
                    message = MovieNightPollOutcome.invalidContext.message
                    return .invalidContext
                }
            }
            outcome = result
            message = result.message
            switch result {
            case .confirmed(let id), .acceptedPendingSync(let id):
                submission = nil
                guard let accepted = acceptedBallot(command: command, operationID: id) else {
                    invalidateBaseline()
                    message = "Die Annahme lässt sich nicht eindeutig zuordnen. Prüfe den aktuellen Antwortstand."
                    return result
                }
                // A newer projection can require review, but it can never
                // substitute for this transaction's own accepted baseline.
                ballotBaseline = accepted
                baselineAnswers = answers
                if let snapshot, snapshot.issue == nil {
                    pollBaseline = snapshot.input.poll
                    requiresReview = snapshot.own != [accepted]
                } else { invalidateBaseline() }
            case .unchanged:
                submission = nil
            case .storageFailure:
                message = "\(result.message) Deine Eingaben bleiben erhalten. Speicherung prüfen verwendet denselben Auftrag."
            case .conflict:
                submission = nil
                invalidateBaseline()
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

    private static func decisions(for ballot: MovieNightPollBallot?, poll: MovieNightPoll) -> [UUID: MovieNightPollDecision]? {
        guard let ballot else { return [:] }
        guard let content = try? ballot.dateContent(for: poll) else { return nil }
        return Dictionary(uniqueKeysWithValues: content.answers.map { ($0.optionID, $0.decision) })
    }

    private static func ownBallots(poll: MovieNightPoll, memberID: UUID?, ballots: [MovieNightPollBallot]) -> [MovieNightPollBallot] {
        guard let memberID else { return [] }
        return ballots.filter { $0.groupId == poll.groupId && $0.pollID == poll.id && $0.memberID == memberID }
    }
}
