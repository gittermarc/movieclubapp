import Foundation

nonisolated enum MovieNightEffectiveResponses {
    enum Validity: Equatable, Sendable { case current, open, needsAnswer }

    struct Value: Equatable, Sendable {
        let validity: Validity
        let decision: MovieNightResponse.Decision
    }

    static func project(term: MovieNightTermIdentity?, hasResponse: Bool,
                        decision: MovieNightResponse.Decision?, payload: MovieNightPlanningPayload?,
                        userID: UUID?, respondedAt: Date?) -> Value {
        guard hasResponse else { return Value(validity: .open, decision: .pending) }
        guard let term else { return Value(validity: .needsAnswer, decision: .pending) }
        if let payload {
            guard let bound = try? payload.decode(MovieNightAnswerContext.self, keys: MovieNightAnswerContext.keys),
                  bound.schemaVersion == 1, bound.term == term, bound.userID == userID,
                  bound.decision == decision,
                  let respondedAt, bound.responseMilliseconds == (try? MovieNightTermIdentity.milliseconds(respondedAt))
            else { return Value(validity: .needsAnswer, decision: .pending) }
        } else if term.revisionID != nil {
            return Value(validity: .needsAnswer, decision: .pending)
        }
        return Value(validity: decision == .pending ? .open : .current, decision: decision ?? .pending)
    }

    static func project(event: MovieNightEvent, response: MovieNightResponse?) -> Value {
        project(term: try? event.termIdentity(), hasResponse: response?.eventId == event.id,
            decision: response?.decision, payload: response?.answerContextPayload,
            userID: response?.userId, respondedAt: response?.respondedAt)
    }

    struct Counts: Equatable, Sendable {
        let accepted: Int
        let declined: Int
        let open: Int
        let needsAnswer: Int
    }

    static func counts(event: MovieNightEvent, responses: [MovieNightResponse], members: Set<UUID>) -> Counts {
        let values = members.map { member in
            project(event: event, response: responses.filter { $0.userId == member && $0.eventId == event.id }
                .max { prefers(project(event: event, response: $1), at: $1.respondedAt,
                    over: project(event: event, response: $0), at: $0.respondedAt) })
        }
        return Counts(accepted: values.filter { $0.decision == .accepted }.count,
            declined: values.filter { $0.decision == .declined }.count,
            open: values.filter { $0.decision == .pending }.count,
            needsAnswer: values.filter { $0.validity == .needsAnswer }.count)
    }

    static func status(event: MovieNightEvent, responses: [MovieNightResponse], members: Set<UUID>) -> MovieNightEvent.Status {
        guard event.status != .cancelled, event.completionPayload == nil else { return event.status }
        if event.hasExplicitScheduling { return .scheduled }
        // An opaque scheduling value must not be interpreted as an absent fact.
        if event.schedulingIssue != nil { return event.status }
        let value = counts(event: event, responses: responses, members: members)
        return automaticStatus(accepted: value.accepted, members: members.count)
    }

    static func automaticStatus(accepted: Int, members: Int) -> MovieNightEvent.Status {
        members > 0 && accepted == members ? .scheduled : .open
    }

    /// Timestamp orders answers only; it never proves their term validity.
    static func newer(decision: MovieNightResponse.Decision, at date: Date,
                      than previous: MovieNightResponse.Decision, at previousDate: Date) -> Bool {
        date > previousDate || (date == previousDate && decision.rawValue < previous.rawValue)
    }

    static func prefers(_ candidate: Value, at date: Date, over previous: Value, at previousDate: Date) -> Bool {
        let candidateMatches = candidate.validity != .needsAnswer
        let previousMatches = previous.validity != .needsAnswer
        if candidateMatches != previousMatches { return candidateMatches }
        return newer(decision: candidate.decision, at: date, than: previous.decision, at: previousDate)
    }
}
