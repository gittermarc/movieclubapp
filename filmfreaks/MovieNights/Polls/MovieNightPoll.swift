import Foundation

nonisolated enum MovieNightPollStatus: String, Codable, Sendable {
    case open, cancelled, claimed, resolved
}

nonisolated struct MovieNightPollStatusContent: Codable, Equatable, Sendable {
    var schemaVersion = 1
    let status: MovieNightPollStatus
    var finalization: MovieNightPollFinalizationPlan? = nil
    var deliveryAttemptID: UUID? = nil
    var filmApplications: [MovieNightFilmPollApplication]? = nil
    static let keys: Set<String> = ["schemaVersion", "status", "finalization", "deliveryAttemptID", "filmApplications"]
}

/// Common envelope. A reserved result ID is identity only, never an Event.
nonisolated struct MovieNightPoll: Codable, Equatable, Sendable, Identifiable {
    var schemaVersion = 1
    let id: UUID
    let groupId: String
    let creatorID: UUID
    var title: String
    var note: String?
    let createdAt: Date
    var updatedAt: Date
    let resultEventID: UUID
    var revision: UUID
    let payload: MovieNightPollPayload
    var statusPayload: MovieNightPollPayload
    var extraFields: [String: MovieNightCompletionJSON] = [:]

    init(schemaVersion: Int = 1, id: UUID, groupId: String, creatorID: UUID,
         title: String, note: String?, createdAt: Date, updatedAt: Date,
         payload: MovieNightPollPayload, statusPayload: MovieNightPollPayload,
         resultEventID: UUID, revision: UUID) {
        self.schemaVersion = schemaVersion; self.id = id; self.groupId = groupId
        self.creatorID = creatorID; self.title = title; self.note = note
        self.createdAt = createdAt; self.updatedAt = updatedAt
        self.payload = payload; self.statusPayload = statusPayload
        self.resultEventID = resultEventID; self.revision = revision
    }

    func dateContent() throws -> MovieNightDatePollContent {
        guard schemaVersion == 1, extraFields.isEmpty else { throw MovieNightPollError.unreadable }
        let content = try payload.decode(MovieNightDatePollContent.self, keys: MovieNightDatePollContent.keys)
        try content.validate()
        return content
    }

    func kind() throws -> MovieNightPollKind {
        guard schemaVersion == 1, extraFields.isEmpty else { throw MovieNightPollError.unreadable }
        return try payload.kind()
    }

    func filmContent() throws -> MovieNightFilmPollContent {
        guard schemaVersion == 1, extraFields.isEmpty else { throw MovieNightPollError.unreadable }
        let content = try payload.decode(MovieNightFilmPollContent.self, keys: MovieNightFilmPollContent.keys)
        try content.validate()
        guard content.eventID == resultEventID else { throw MovieNightPollError.unreadable }
        return content
    }

    func status() throws -> MovieNightPollStatus {
        guard schemaVersion == 1, extraFields.isEmpty else { throw MovieNightPollError.unreadable }
        let value = try statusPayload.decode(MovieNightPollStatusContent.self, keys: MovieNightPollStatusContent.keys)
        switch value.status {
        case .open, .cancelled:
            guard value.finalization == nil, value.deliveryAttemptID == nil, value.filmApplications == nil else { throw MovieNightPollError.unreadable }
        case .claimed, .resolved:
            guard let plan = value.finalization else { throw MovieNightPollError.unreadable }
            try plan.validate()
            guard plan.pollID == id, plan.groupID == groupId, plan.actorID == creatorID,
                  plan.baseline.payload == payload, plan.baseline.resultEventID == resultEventID,
                  plan.baseline.title == title, plan.baseline.note == note,
                  plan.baseline.createdAt == createdAt, revision == plan.operationID,
                  updatedAt == plan.requestedAt else { throw MovieNightPollError.unreadable }
            let applications = value.filmApplications ?? []
            guard (plan.isFilm || applications.isEmpty),
                  Set(applications.map(\.authorizationID)).count == applications.count else { throw MovieNightPollError.unreadable }
            for application in applications { try application.validate(plan: plan) }
        }
        return value.status
    }

    func finalizationPlan() throws -> MovieNightPollFinalizationPlan? {
        _ = try status()
        return try statusPayload.decode(MovieNightPollStatusContent.self,
            keys: MovieNightPollStatusContent.keys).finalization
    }

    func finalizationDeliveryAttemptID() throws -> UUID? {
        _ = try status()
        return try statusPayload.decode(MovieNightPollStatusContent.self,
            keys: MovieNightPollStatusContent.keys).deliveryAttemptID
    }

    func finalizationFilmApplications() throws -> [MovieNightFilmPollApplication] {
        _ = try status()
        return try statusPayload.decode(MovieNightPollStatusContent.self,
            keys: MovieNightPollStatusContent.keys).filmApplications ?? []
    }

    func filmApplications() throws -> [MovieNightFilmPollApplication] { try finalizationFilmApplications() }

    var contentRevision: UUID? {
        switch try? kind() {
        case .date: return try? dateContent().contentRevision
        case .film: return try? filmContent().contentRevision
        case nil: return nil
        }
    }
    var issue: String? {
        do { try validate(); return nil }
        catch { return error.localizedDescription }
    }

    func validate() throws {
        guard !groupId.isEmpty, createdAt.timeIntervalSince1970.isFinite,
              updatedAt.timeIntervalSince1970.isFinite else { throw MovieNightPollError.unreadable }
        try Self.validateText(title: title, note: note)
        switch try kind() {
        case .date: _ = try dateContent()
        case .film: _ = try filmContent()
        }
        _ = try status()
    }

    static func validateText(title: String, note: String?) throws {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              title.count <= MovieNightPollLimits.maximumTitleCharacters else {
            throw MovieNightPollError.invalidInput("Der Titel benötigt 1 bis 80 Zeichen.")
        }
        guard (note?.count ?? 0) <= MovieNightPollLimits.maximumNoteCharacters else {
            throw MovieNightPollError.invalidInput("Die Notiz darf höchstens 1000 Zeichen enthalten.")
        }
    }
}

nonisolated extension MovieNightPoll {
    private static let knownKeys: Set<String> = ["schemaVersion", "id", "groupId", "creatorID", "title", "note",
        "createdAt", "updatedAt", "resultEventID", "revision", "payload", "statusPayload"]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: MovieNightPollCodingKey.self)
        schemaVersion = try c.decode(Int.self, forKey: .init("schemaVersion"))
        id = try c.decode(UUID.self, forKey: .init("id"))
        groupId = try c.decode(String.self, forKey: .init("groupId"))
        creatorID = try c.decode(UUID.self, forKey: .init("creatorID"))
        title = try c.decode(String.self, forKey: .init("title"))
        note = try c.decodeIfPresent(String.self, forKey: .init("note"))
        createdAt = try c.decode(Date.self, forKey: .init("createdAt"))
        updatedAt = try c.decode(Date.self, forKey: .init("updatedAt"))
        resultEventID = try c.decode(UUID.self, forKey: .init("resultEventID"))
        revision = try c.decode(UUID.self, forKey: .init("revision"))
        payload = try c.decode(MovieNightPollPayload.self, forKey: .init("payload"))
        statusPayload = try c.decode(MovieNightPollPayload.self, forKey: .init("statusPayload"))
        for key in c.allKeys where !Self.knownKeys.contains(key.stringValue) {
            extraFields[key.stringValue] = try c.decode(MovieNightCompletionJSON.self, forKey: key)
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: MovieNightPollCodingKey.self)
        try c.encode(schemaVersion, forKey: .init("schemaVersion")); try c.encode(id, forKey: .init("id"))
        try c.encode(groupId, forKey: .init("groupId")); try c.encode(creatorID, forKey: .init("creatorID"))
        try c.encode(title, forKey: .init("title")); try c.encodeIfPresent(note, forKey: .init("note"))
        try c.encode(createdAt, forKey: .init("createdAt")); try c.encode(updatedAt, forKey: .init("updatedAt"))
        try c.encode(resultEventID, forKey: .init("resultEventID")); try c.encode(revision, forKey: .init("revision"))
        try c.encode(payload, forKey: .init("payload")); try c.encode(statusPayload, forKey: .init("statusPayload"))
        for (key, value) in extraFields where !Self.knownKeys.contains(key) {
            try c.encode(value, forKey: .init(key))
        }
    }
}

nonisolated struct MovieNightPollCodingKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(_ value: String) { stringValue = value }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
}
