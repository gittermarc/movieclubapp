import Foundation

/// Unknown nested additions lock the whole claim before any derived poll can
/// replace its original status string. Snapshot reads fail without rewriting.
nonisolated enum MovieNightPollFinalizationDecoding {
    static func plan(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "operationID", "baseline", "selectedOptionID",
            "actorID", "actorName", "requestedAt", "memberIDs", "ballots", "evaluation", "resultEvent", "filmDecision"])
        guard let event = value["resultEvent"] else {
            throw MovieNightPollError.unreadable
        }
        if let decision = value["filmDecision"] {
            try filmDecision(decision)
        } else if let evaluation = value["evaluation"] {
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
        } else { throw MovieNightPollError.unreadable }
        try eventShape(event)
    }

    static func eventShape(_ event: MovieNightCompletionJSON) throws {
        let value = try object(event, keys: ["id", "groupId", "proposedStart", "createdAt", "updatedAt",
            "proposerUserId", "proposerName", "suggestedMovie", "note", "status", "completionPayload",
            "planningPayload", "schedulingPayload"])
        if let ref = value["suggestedMovie"] { try movieRef(ref) }
    }

    static func application(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "authorizationID", "eventBaseline", "authorizedAt", "actorID"])
        guard let event = value["eventBaseline"] else { throw MovieNightPollError.unreadable }
        try eventShape(event)
    }

    private static func movieRef(_ raw: MovieNightCompletionJSON) throws {
        if case .null = raw { return }
        _ = try object(raw, keys: ["movieId", "title", "year", "posterPath", "tmdbId"])
    }

    private static func filmDecision(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "selectedMovie", "method", "evaluation", "eligibleMovieRefs", "eventBaseline"])
        guard let evaluation = value["evaluation"], let event = value["eventBaseline"],
              let selected = value["selectedMovie"], case .array(let refs)? = value["eligibleMovieRefs"] else {
            throw MovieNightPollError.unreadable
        }
        try movieRef(selected)
        for ref in refs { try movieRef(ref) }
        try eventShape(event)
        let counts = try object(evaluation, keys: ["pollID", "groupID", "contentRevision", "options", "respondedMemberIDs",
            "openMemberIDs", "withdrawnMemberIDs", "ownState", "ownFavoriteOptionIDs", "leadingSelectableOptionIDs",
            "usedBallotRevisions", "ignoredMembers"])
        if case .array(let options)? = counts["options"] {
            for option in options {
                let row = try object(option, keys: ["option", "votes", "ownFavorite", "availability"])
                guard let option = row["option"] else { throw MovieNightPollError.unreadable }
                let film = try object(option, keys: ["id", "movieRef"])
                guard let ref = film["movieRef"] else { throw MovieNightPollError.unreadable }
                try movieRef(ref)
            }
        }
        if case .array(let revisions)? = counts["usedBallotRevisions"] {
            for revision in revisions { _ = try object(revision, keys: ["memberID", "revision"]) }
        }
    }

    static func record(_ raw: MovieNightCompletionJSON) throws {
        let value = try object(raw, keys: ["schemaVersion", "plan", "activationID", "profileActivationID",
            "phase", "poll", "cloudPending", "targetRemoved", "isRetired", "pendingFilmApplication"])
        guard let nested = value["plan"] else { throw MovieNightPollError.unreadable }
        try plan(nested)
        if let pending = value["pendingFilmApplication"] { try application(pending) }
    }

    private static func object(_ raw: MovieNightCompletionJSON,
        keys: Set<String>) throws -> [String: MovieNightCompletionJSON] {
        guard case .object(let value) = raw, Set(value.keys).isSubset(of: keys) else {
            throw MovieNightPollError.unreadable
        }
        return value
    }
}

nonisolated extension MovieNightPollFinalizationPlan {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, operationID, baseline, selectedOptionID, actorID, actorName
        case requestedAt, memberIDs, ballots, evaluation, resultEvent, filmDecision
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
        evaluation = try c.decodeIfPresent(MovieNightDatePollEvaluation.self, forKey: .evaluation)
        filmDecision = try c.decodeIfPresent(MovieNightFilmPollDecision.self, forKey: .filmDecision)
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
        try c.encodeIfPresent(evaluation, forKey: .evaluation)
        try c.encodeIfPresent(filmDecision, forKey: .filmDecision)
        try c.encode(resultEvent, forKey: .resultEvent)
    }
}

nonisolated extension MovieNightPollFinalizationRecord {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, plan, activationID, profileActivationID, phase, poll, cloudPending, targetRemoved, isRetired, pendingFilmApplication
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
        pendingFilmApplication = try c.decodeIfPresent(MovieNightFilmPollApplication.self, forKey: .pendingFilmApplication)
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
        try c.encodeIfPresent(pendingFilmApplication, forKey: .pendingFilmApplication)
    }
}
