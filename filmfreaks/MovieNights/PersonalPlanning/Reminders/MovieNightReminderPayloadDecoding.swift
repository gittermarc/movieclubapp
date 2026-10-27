import Foundation

/// Reject unknown fields at every decoding entry, including plain JSONDecoder.
/// Memberwise initializers remain available because these live in extensions.
nonisolated extension MovieNightReminderPayload {
    init(from decoder: Decoder) throws {
        try MovieNightReminderDecoding.check(decoder, keys: ["schemaVersion", "groupID", "eventID",
            "recipientID", "choiceID", "scheduleGeneration", "term"])
        let c = try decoder.container(keyedBy: MovieNightReminderPayloadKeys.self)
        self.init(schemaVersion: try c.decode(Int.self, forKey: .schemaVersion),
            groupID: try c.decode(String.self, forKey: .groupID),
            eventID: try c.decode(UUID.self, forKey: .eventID),
            recipientID: try c.decode(UUID.self, forKey: .recipientID),
            choiceID: try c.decode(UUID.self, forKey: .choiceID),
            scheduleGeneration: try c.decode(UInt64.self, forKey: .scheduleGeneration),
            term: try c.decode(MovieNightReminderStrictTerm.self, forKey: .term).value)
        try validate()
    }
}

nonisolated extension MovieNightReminderDeliveryReceipt {
    init(from decoder: Decoder) throws {
        try MovieNightReminderDecoding.check(decoder, keys: ["schemaVersion", "requestID", "payload", "confirmedAt"])
        let c = try decoder.container(keyedBy: MovieNightReminderReceiptKeys.self)
        self.init(schemaVersion: try c.decode(Int.self, forKey: .schemaVersion),
            requestID: try c.decode(String.self, forKey: .requestID),
            payload: try c.decode(MovieNightReminderPayload.self, forKey: .payload),
            confirmedAt: try c.decode(Date.self, forKey: .confirmedAt))
        guard schemaVersion == 1, requestID == payload.requestID,
              confirmedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw MovieNightReminderValueError.invalid
        }
    }
}

private nonisolated struct MovieNightReminderStrictTerm: Decodable {
    let value: MovieNightTermIdentity
    init(from decoder: Decoder) throws {
        try MovieNightReminderDecoding.check(decoder, keys: MovieNightTermIdentity.keys)
        value = try MovieNightTermIdentity(from: decoder)
    }
}

private nonisolated enum MovieNightReminderDecoding {
    nonisolated struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { return nil }
    }

    static func check(_ decoder: Decoder, keys: Set<String>) throws {
        let c = try decoder.container(keyedBy: Key.self)
        guard Set(c.allKeys.map(\.stringValue)).isSubset(of: keys) else {
            throw MovieNightReminderValueError.invalid
        }
    }
}

private nonisolated enum MovieNightReminderPayloadKeys: String, CodingKey {
    case schemaVersion, groupID, eventID, recipientID, choiceID, scheduleGeneration, term
}

private nonisolated enum MovieNightReminderReceiptKeys: String, CodingKey {
    case schemaVersion, requestID, payload, confirmedAt
}
