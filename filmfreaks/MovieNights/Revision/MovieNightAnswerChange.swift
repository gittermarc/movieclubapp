import Foundation

nonisolated struct MovieNightAnswerChange: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let operationID: UUID
    let term: MovieNightTermIdentity
    let userID: UUID
    let userName: String
    let decision: MovieNightResponse.Decision
    let expectedResponse: MovieNightResponse?
    let requestedAt: Date

    init(operationID: UUID = UUID(), term: MovieNightTermIdentity, userID: UUID, userName: String,
         decision: MovieNightResponse.Decision, expectedResponse: MovieNightResponse?, requestedAt: Date = .now) {
        schemaVersion = 1
        self.operationID = operationID
        self.term = term
        self.userID = userID
        self.userName = userName
        self.decision = decision
        self.expectedResponse = expectedResponse
        self.requestedAt = requestedAt
    }

    func response(event: MovieNightEvent, current: MovieNightResponse?, actorID: UUID) throws -> MovieNightResponse? {
        guard schemaVersion == 1 else { throw MovieNightPlanningError.unreadable }
        guard actorID == userID else { throw MovieNightPlanningError.permissionDenied }
        guard event.completionPayload == nil, event.status != .cancelled,
              try event.termIdentity() == term else { throw MovieNightPlanningError.conflict }
        guard current == expectedResponse else { throw MovieNightPlanningError.conflict }
        if let current, current.answerContextIssue(groupID: term.groupID) != nil {
            throw MovieNightPlanningError.unreadable
        }
        if let current, current.answerContextPayload != nil, current.decision == decision,
           MovieNightEffectiveResponses.project(event: event, response: current).validity != .needsAnswer {
            return nil
        }
        let instant = Date(timeIntervalSince1970: Double(try MovieNightTermIdentity.milliseconds(requestedAt)) / 1_000)
        let payload = try MovieNightPlanningPayload(MovieNightAnswerContext(operationID: operationID,
            term: term, userID: userID, decision: decision, respondedAt: instant))
        return MovieNightResponse(eventId: term.eventID, userId: userID, userName: userName,
            decision: decision, respondedAt: instant, answerContextPayload: payload)
    }
}

nonisolated enum MovieNightPlanningCommand: Codable, Hashable, Sendable {
    case change(MovieNightEventChange)
    case answer(MovieNightAnswerChange)

    var id: UUID {
        switch self { case .change(let value): return value.operationID; case .answer(let value): return value.operationID }
    }
    var groupID: String {
        switch self { case .change(let value): return value.baseline.groupId; case .answer(let value): return value.term.groupID }
    }
    var eventID: UUID {
        switch self { case .change(let value): return value.baseline.id; case .answer(let value): return value.term.eventID }
    }
}
