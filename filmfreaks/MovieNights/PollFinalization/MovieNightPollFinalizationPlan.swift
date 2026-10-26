import Foundation

/// The immutable decision and its complete replay plan. It is carried by the
/// claimed poll itself, so another authorized device needs no local intent file.
nonisolated struct MovieNightPollFinalizationPlan: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let operationID: UUID
    let baseline: MovieNightPoll
    let selectedOptionID: UUID
    let actorID: UUID
    let actorName: String
    let requestedAt: Date
    let memberIDs: [UUID]
    let ballots: [MovieNightPollBallot]
    let evaluation: MovieNightDatePollEvaluation?
    let filmDecision: MovieNightFilmPollDecision?
    let resultEvent: MovieNightEvent

    init(baseline: MovieNightPoll, selectedOptionID: UUID, actorID: UUID,
         actorName: String, memberIDs: Set<UUID>, ballots: [MovieNightPollBallot],
         operationID: UUID = UUID(), now: Date = .now) throws {
        let baseline = try MovieNightPollCanonical.value(baseline)
        let ballots = try MovieNightPollCanonical.value(ballots)
        let instant = try MovieNightTermIdentity.milliseconds(now)
        let requestedAt = Date(timeIntervalSince1970: Double(instant) / 1_000)
        guard try baseline.status() == .open, baseline.creatorID == actorID,
              memberIDs.contains(actorID) else { throw MovieNightPollError.permissionDenied }
        let content = try baseline.dateContent()
        guard let selected = content.options.first(where: { $0.id == selectedOptionID }),
              selected.startDate > requestedAt else {
            throw MovieNightPollError.invalidInput("Dieser Termin liegt inzwischen in der Vergangenheit und kann nicht als neuer Filmabend festgelegt werden.")
        }
        self.schemaVersion = 1
        self.operationID = operationID
        self.baseline = baseline
        self.selectedOptionID = selectedOptionID
        self.actorID = actorID
        self.actorName = actorName
        self.requestedAt = requestedAt
        self.memberIDs = memberIDs.sorted { $0.uuidString < $1.uuidString }
        self.ballots = ballots
        self.evaluation = try MovieNightDatePollEvaluation.project(poll: baseline,
            ballots: ballots, currentMemberIDs: memberIDs, ownMemberID: actorID)
        self.filmDecision = nil
        self.resultEvent = try Self.makeEvent(poll: baseline, option: selected,
            operationID: operationID, actorName: actorName, requestedAt: requestedAt)
        try validate()
    }

    var groupID: String { baseline.groupId }
    var pollID: UUID { baseline.id }
    var isFilm: Bool { filmDecision != nil }

    func validate() throws {
        if schemaVersion == 2 { try validateFilm(); return }
        guard schemaVersion == 1, baseline.creatorID == actorID,
              filmDecision == nil,
              try baseline.status() == .open, Set(memberIDs).count == memberIDs.count,
              memberIDs.contains(actorID), requestedAt.timeIntervalSince1970.isFinite,
              let option = try baseline.dateContent().options.first(where: { $0.id == selectedOptionID }),
              option.startDate > requestedAt else { throw MovieNightPollError.unreadable }
        let expected = try MovieNightDatePollEvaluation.project(poll: baseline, ballots: ballots,
            currentMemberIDs: Set(memberIDs), ownMemberID: actorID)
        guard evaluation == expected,
              resultEvent == (try Self.makeEvent(poll: baseline, option: option,
                operationID: operationID, actorName: actorName, requestedAt: requestedAt)) else {
            throw MovieNightPollError.unreadable
        }
    }

    func canonicalized() throws -> Self { try MovieNightPollCanonical.value(self) }

    var claimedPoll: MovieNightPoll {
        get throws { try poll(status: .claimed, deliveryAttemptID: nil, filmApplications: []) }
    }

    func deliveryPoll(attemptID: UUID, filmApplications: [MovieNightFilmPollApplication] = []) throws -> MovieNightPoll {
        try poll(status: .claimed, deliveryAttemptID: attemptID, filmApplications: filmApplications)
    }

    func resolvedPoll(deliveryAttemptID: UUID?, filmApplications: [MovieNightFilmPollApplication] = []) throws -> MovieNightPoll {
        try poll(status: .resolved, deliveryAttemptID: deliveryAttemptID, filmApplications: filmApplications)
    }

    func applicationPoll(filmApplications: [MovieNightFilmPollApplication], deliveryAttemptID: UUID?) throws -> MovieNightPoll {
        try poll(status: .claimed, deliveryAttemptID: deliveryAttemptID, filmApplications: filmApplications)
    }

    private func poll(status: MovieNightPollStatus, deliveryAttemptID: UUID?,
                      filmApplications: [MovieNightFilmPollApplication]) throws -> MovieNightPoll {
        try validate()
        for application in filmApplications { try application.validate(plan: self) }
        guard Set(filmApplications.map(\.authorizationID)).count == filmApplications.count else { throw MovieNightPollError.unreadable }
        var poll = baseline
        poll.revision = operationID
        poll.updatedAt = requestedAt
        poll.statusPayload = try MovieNightPollPayload(MovieNightPollStatusContent(status: status,
            finalization: self, deliveryAttemptID: deliveryAttemptID,
            filmApplications: filmApplications.isEmpty ? nil : filmApplications))
        return poll
    }

    private static func makeEvent(poll: MovieNightPoll, option: MovieNightPollDateOption,
                                  operationID: UUID, actorName: String,
                                  requestedAt: Date) throws -> MovieNightEvent {
        let term = try MovieNightTermIdentity(groupID: poll.groupId, eventID: poll.resultEventID,
            revisionID: operationID, start: option.startDate)
        let planning = MovieNightPlanningState(term: term, operationID: operationID)
        let scheduling = try MovieNightSchedulingState(kind: .established, term: term,
            operationID: operationID, memberID: poll.creatorID, memberName: actorName,
            changedAt: requestedAt)
        let note = poll.note.map { poll.title + "\n\n" + $0 } ?? poll.title
        return MovieNightEvent(id: poll.resultEventID, groupId: poll.groupId,
            proposedStart: option.startDate, createdAt: requestedAt, updatedAt: requestedAt,
            proposerUserId: poll.creatorID, proposerName: actorName, suggestedMovie: nil,
            note: note, status: .scheduled,
            planningPayload: try MovieNightPlanningPayload(planning),
            schedulingPayload: try MovieNightPlanningPayload(scheduling))
    }
}
