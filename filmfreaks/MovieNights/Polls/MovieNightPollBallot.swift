import Foundation

nonisolated enum MovieNightPollDecision: String, Codable, Equatable, Sendable {
    case yes, maybe, no
}

nonisolated struct MovieNightPollAnswer: Codable, Equatable, Sendable {
    let optionID: UUID
    let decision: MovieNightPollDecision
}

nonisolated struct MovieNightDatePollBallotContent: Codable, Equatable, Sendable {
    var schemaVersion = 1
    var kind = "date"
    let contentRevision: UUID
    /// The entire own answer set. Empty is a durable withdrawal, not absence.
    let answers: [MovieNightPollAnswer]
    static let keys: Set<String> = ["schemaVersion", "kind", "contentRevision", "answers"]

    func validate(for content: MovieNightDatePollContent) throws {
        guard schemaVersion == 1, kind == "date", contentRevision == content.contentRevision,
              Set(answers.map(\.optionID)).count == answers.count else { throw MovieNightPollError.unreadable }
        let allowed = Set(content.options.map(\.id))
        guard answers.allSatisfy({ allowed.contains($0.optionID) }) else { throw MovieNightPollError.unreadable }
    }
}

nonisolated struct MovieNightPollBallot: Codable, Equatable, Sendable {
    var schemaVersion = 1
    let groupId: String
    let pollID: UUID
    let memberID: UUID
    var revision: UUID
    var updatedAt: Date
    var payload: MovieNightPollPayload
    var extraFields: [String: MovieNightCompletionJSON] = [:]

    init(schemaVersion: Int = 1, groupId: String, pollID: UUID, memberID: UUID,
         revision: UUID, updatedAt: Date, payload: MovieNightPollPayload) {
        self.schemaVersion = schemaVersion; self.groupId = groupId; self.pollID = pollID
        self.memberID = memberID; self.revision = revision; self.updatedAt = updatedAt; self.payload = payload
    }

    func dateContent(for poll: MovieNightPoll) throws -> MovieNightDatePollBallotContent {
        guard schemaVersion == 1, extraFields.isEmpty, groupId == poll.groupId,
              pollID == poll.id, updatedAt.timeIntervalSince1970.isFinite else { throw MovieNightPollError.unreadable }
        let content = try payload.decode(MovieNightDatePollBallotContent.self, keys: MovieNightDatePollBallotContent.keys)
        try content.validate(for: poll.dateContent())
        return content
    }

    func filmContent(for poll: MovieNightPoll) throws -> MovieNightFilmPollBallotContent {
        guard schemaVersion == 1, extraFields.isEmpty, groupId == poll.groupId,
              pollID == poll.id, updatedAt.timeIntervalSince1970.isFinite else { throw MovieNightPollError.unreadable }
        let content = try payload.decode(MovieNightFilmPollBallotContent.self, keys: MovieNightFilmPollBallotContent.keys)
        try content.validate(for: poll.filmContent())
        return content
    }

    func validate(for poll: MovieNightPoll) throws {
        switch try poll.kind() {
        case .date: _ = try dateContent(for: poll)
        case .film: _ = try filmContent(for: poll)
        }
    }

    func hasEquivalentAnswers(to other: MovieNightPollBallot, for poll: MovieNightPoll) throws -> Bool {
        switch try poll.kind() {
        case .date:
            let first = try dateContent(for: poll).answers
            let second = try other.dateContent(for: poll).answers
            let order: (MovieNightPollAnswer, MovieNightPollAnswer) -> Bool = { $0.optionID.uuidString < $1.optionID.uuidString }
            return first.sorted(by: order) == second.sorted(by: order)
        case .film:
            let first = try filmContent(for: poll)
            let second = try other.filmContent(for: poll)
            return first.state == second.state && Set(first.favoriteOptionIDs) == Set(second.favoriteOptionIDs)
        }
    }
}

nonisolated extension MovieNightPollBallot {
    private static let knownKeys: Set<String> = ["schemaVersion", "groupId", "pollID", "memberID", "revision", "updatedAt", "payload"]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: MovieNightPollCodingKey.self)
        schemaVersion = try c.decode(Int.self, forKey: .init("schemaVersion"))
        groupId = try c.decode(String.self, forKey: .init("groupId"))
        pollID = try c.decode(UUID.self, forKey: .init("pollID"))
        memberID = try c.decode(UUID.self, forKey: .init("memberID"))
        revision = try c.decode(UUID.self, forKey: .init("revision"))
        updatedAt = try c.decode(Date.self, forKey: .init("updatedAt"))
        payload = try c.decode(MovieNightPollPayload.self, forKey: .init("payload"))
        for key in c.allKeys where !Self.knownKeys.contains(key.stringValue) {
            extraFields[key.stringValue] = try c.decode(MovieNightCompletionJSON.self, forKey: key)
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: MovieNightPollCodingKey.self)
        try c.encode(schemaVersion, forKey: .init("schemaVersion")); try c.encode(groupId, forKey: .init("groupId"))
        try c.encode(pollID, forKey: .init("pollID")); try c.encode(memberID, forKey: .init("memberID"))
        try c.encode(revision, forKey: .init("revision")); try c.encode(updatedAt, forKey: .init("updatedAt"))
        try c.encode(payload, forKey: .init("payload"))
        for (key, value) in extraFields where !Self.knownKeys.contains(key) {
            try c.encode(value, forKey: .init(key))
        }
    }
}
