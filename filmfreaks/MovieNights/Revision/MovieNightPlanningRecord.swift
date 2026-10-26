import Foundation

/// Confirmed receipt and recovery seed inside the existing snapshot. This is
/// not another event collection or transport. Order is acceptance order, never
/// the device clock. Receipts survive ACKs to make operation retries idempotent.
nonisolated struct MovieNightPlanningRecord: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let command: MovieNightPlanningCommand
    let actorID: UUID
    let activationID: UUID
    let profileActivationID: UUID
    let event: MovieNightEvent?
    let response: MovieNightResponse?
    let activity: MovieNightActivityEvent?
    var cloudPending: Bool
    /// A confirmed remote tombstone revokes even an outstanding original create.
    var sourceRemoved: Bool? = nil

    var id: UUID { command.id }
    var groupID: String { command.groupID }
    var eventID: UUID { command.eventID }

    func validate() throws {
        guard schemaVersion == 1, !groupID.isEmpty,
              event.map({ $0.id == eventID && $0.groupId == groupID }) ?? true,
              response.map({ $0.eventId == eventID && $0.userId == actorID }) ?? true else {
            throw MovieNightPlanningError.unreadable
        }
        if let activity {
            guard activity.id == id, activity.groupId == groupID, activity.eventId == eventID,
                  activity.actorUserId == actorID else { throw MovieNightPlanningError.unreadable }
        }
        switch command {
        case .change(let change):
            guard change.schemaVersion == 1, let event else { throw MovieNightPlanningError.unreadable }
            var expected = try change.apply(to: change.baseline, actorID: actorID)
            // Receipts written before field-revision/proof support contain the
            // schema-1 planning payload produced by that same PR-01 command.
            if let stored = try event.planningState(), stored.schemaVersion == 1,
               let generated = try expected.planningState(),
               generated.filmSelectionOperations?.isEmpty == true {
                expected.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
                    term: generated.term, operationID: generated.operationID))
            }
            guard expected == event else {
                throw MovieNightPlanningError.unreadable
            }
        case .answer(let answer):
            try answer.term.validate(groupID: groupID, eventID: eventID)
            let bound = try response?.answerContextPayload?.decode(MovieNightAnswerContext.self, keys: MovieNightAnswerContext.keys)
            guard answer.schemaVersion == 1, answer.userID == actorID, let response,
                  bound?.operationID == id, bound?.term == answer.term,
                  bound?.userID == actorID, bound?.decision == answer.decision,
                  response.decision == answer.decision, response.userName == answer.userName,
                  bound?.responseMilliseconds == (try MovieNightTermIdentity.milliseconds(answer.requestedAt)),
                  bound?.responseMilliseconds == (try MovieNightTermIdentity.milliseconds(response.respondedAt)) else {
                throw MovieNightPlanningError.unreadable
            }
        }
    }
}
