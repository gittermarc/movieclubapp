import Foundation

/// Unknown nested additions lock the whole claim before any derived poll can
/// replace its original status string. Snapshot reads fail without rewriting.
nonisolated enum MovieNightPollFinalizationDecoding {
    static func plan(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "operationID", "baseline", "selectedOptionID",
            "actorID", "actorName", "requestedAt", "memberIDs", "ballots", "evaluation", "resultEvent"])
        guard let evaluation = value["evaluation"], let event = value["resultEvent"] else {
            throw MovieNightPollError.unreadable
        }
        let counts = try object(evaluation, keys: ["pollID", "groupID", "contentRevision", "options",
            "usedBallotRevisions", "ignoredMembers"])
        if case .array(let options)? = counts["options"] {
            for option in options {
                let row = try object(option, keys: ["option", "yes", "maybe", "no", "open", "ownDecision", "rank", "isTied"])
                if let instant = row["option"] { _ = try object(instant, keys: ["id", "utcMinute"]) }
            }
        }
        if case .array(let revisions)? = counts["usedBallotRevisions"] {
            for revision in revisions { _ = try object(revision, keys: ["memberID", "revision"]) }
        }
        _ = try object(event, keys: ["id", "groupId", "proposedStart", "createdAt", "updatedAt",
            "proposerUserId", "proposerName", "suggestedMovie", "note", "status", "completionPayload",
            "planningPayload", "schedulingPayload"])
    }

    static func record(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "plan", "activationID", "profileActivationID",
            "phase", "poll", "cloudPending", "targetRemoved", "isRetired"])
        guard let nested = value["plan"] else { throw MovieNightPollError.unreadable }
        try plan(nested)
    }

    private static func object(_ raw: MovieNightCompletionJSON,
        keys: Set<String>) throws -> [String: MovieNightCompletionJSON] {
        guard case .object(let value) = raw, Set(value.keys).isSubset(of: keys) else {
            throw MovieNightPollError.unreadable
        }
        return value
    }
}

extension MovieNightPollFinalizationPlan {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, operationID, baseline, selectedOptionID, actorID, actorName
        case requestedAt, memberIDs, ballots, evaluation, resultEvent
    }

    init(from decoder: Decoder) throws {
        try MovieNightPollFinalizationDecoding.plan(MovieNightCompletionJSON(from: decoder))
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        operationID = try c.decode(UUID.self, forKey: .operationID)
        baseline = try c.decode(MovieNightPoll.self, forKey: .baseline)
        selectedOptionID = try c.decode(UUID.self, forKey: .selectedOptionID)
        actorID = try c.decode(UUID.self, forKey: .actorID)
        actorName = try c.decode(String.self, forKey: .actorName)
        requestedAt = try c.decode(Date.self, forKey: .requestedAt)
        memberIDs = try c.decode([UUID].self, forKey: .memberIDs)
        ballots = try c.decode([MovieNightPollBallot].self, forKey: .ballots)
        evaluation = try c.decode(MovieNightDatePollEvaluation.self, forKey: .evaluation)
        resultEvent = try c.decode(MovieNightEvent.self, forKey: .resultEvent)
        try validate()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(operationID, forKey: .operationID)
        try c.encode(baseline, forKey: .baseline)
        try c.encode(selectedOptionID, forKey: .selectedOptionID)
        try c.encode(actorID, forKey: .actorID)
        try c.encode(actorName, forKey: .actorName)
        try c.encode(requestedAt, forKey: .requestedAt)
        try c.encode(memberIDs, forKey: .memberIDs)
        try c.encode(ballots, forKey: .ballots)
        try c.encode(evaluation, forKey: .evaluation)
        try c.encode(resultEvent, forKey: .resultEvent)
    }
}

extension MovieNightPollFinalizationRecord {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, plan, activationID, profileActivationID, phase, poll, cloudPending, targetRemoved, isRetired
    }

    init(from decoder: Decoder) throws {
        try MovieNightPollFinalizationDecoding.record(MovieNightCompletionJSON(from: decoder))
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        plan = try c.decode(MovieNightPollFinalizationPlan.self, forKey: .plan)
        activationID = try c.decode(UUID.self, forKey: .activationID)
        profileActivationID = try c.decode(UUID.self, forKey: .profileActivationID)
        phase = try c.decode(Phase.self, forKey: .phase)
        poll = try c.decodeIfPresent(MovieNightPoll.self, forKey: .poll)
        cloudPending = try c.decode(Bool.self, forKey: .cloudPending)
        targetRemoved = try c.decode(Bool.self, forKey: .targetRemoved)
        isRetired = try c.decodeIfPresent(Bool.self, forKey: .isRetired) ?? false
        try validate()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(plan, forKey: .plan)
        try c.encode(activationID, forKey: .activationID)
        try c.encode(profileActivationID, forKey: .profileActivationID)
        try c.encode(phase, forKey: .phase)
        try c.encodeIfPresent(poll, forKey: .poll)
        try c.encode(cloudPending, forKey: .cloudPending)
        try c.encode(targetRemoved, forKey: .targetRemoved)
        try c.encode(isRetired, forKey: .isRetired)
    }
}
