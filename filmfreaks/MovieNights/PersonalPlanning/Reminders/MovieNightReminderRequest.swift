import CryptoKit
import Foundation

/// A deliberately narrow namespace: never clear or replace other app requests.
nonisolated enum MovieNightReminderNamespace {
    static let prefix = "de.marcfechner.the-movie-club.personal-night-reminder.v1."

    static func owns(_ requestID: String) -> Bool { requestID.hasPrefix(prefix) }
}

nonisolated struct MovieNightReminderPayload: Codable, Equatable, Sendable {
    var schemaVersion: Int = 1
    let groupID: String
    let eventID: UUID
    let recipientID: UUID
    let choiceID: UUID
    let scheduleGeneration: UInt64
    let term: MovieNightTermIdentity

    var key: MovieNightReminderKey {
        MovieNightReminderKey(groupID: groupID, memberID: recipientID, eventID: eventID)
    }

    func validate() throws {
        guard schemaVersion == 1, key.isValid, scheduleGeneration > 0 else {
            throw MovieNightReminderValueError.invalid
        }
        try term.validate(groupID: groupID, eventID: eventID)
    }

    var requestID: String {
        // Canonical length-delimited data, independent of JSON/dictionary order
        // and Swift's process-randomized Hasher. No fresh ID on reconciliation.
        let fields = [String(schemaVersion), groupID, eventID.uuidString, recipientID.uuidString,
            choiceID.uuidString, String(scheduleGeneration), String(term.schemaVersion),
            term.revisionID?.uuidString ?? "legacy", String(term.startMilliseconds)]
        let canonical = fields.map { "\($0.utf8.count):\($0)" }.joined()
        let digest = SHA256.hash(data: Data(canonical.utf8)).map { String(format: "%02x", $0) }.joined()
        return MovieNightReminderNamespace.prefix + digest
    }

    static func decode(_ data: Data) throws -> Self {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              Set(object.keys) == Set(["schemaVersion", "groupID", "eventID", "recipientID",
                  "choiceID", "scheduleGeneration", "term"]),
              let term = object["term"] as? [String: Any],
              Set(term.keys).isSubset(of: MovieNightTermIdentity.keys) else {
            throw MovieNightReminderValueError.invalid
        }
        let value = try JSONDecoder().decode(Self.self, from: data)
        try value.validate()
        return value
    }

    func matches(_ choice: MovieNightReminderChoice) -> Bool {
        guard (try? validate()) != nil, (try? choice.validate()) != nil else { return false }
        return key == choice.key && choiceID == choice.choiceID
            && scheduleGeneration == choice.generation && choice.endReason == nil
            && choice.evidence?.state == .ready && term == choice.evidence?.term
    }
}

nonisolated struct MovieNightReminderRequest: Equatable, Sendable {
    let payload: MovieNightReminderPayload
    let fireDate: Date
    let message: MovieNightReminderMessage

    var id: String { payload.requestID }
    var recipientLabel: String { "\(message.memberName) · Profil \(payload.recipientID.uuidString)" }
    var groupLabel: String { "\(message.groupName) · Gruppe \(payload.groupID)" }
    var body: String {
        var lines = [groupLabel, "Für \(recipientLabel)"]
        if let note = message.note { lines.append(note) }
        return lines.joined(separator: "\n")
    }
}

/// Future OS adapters may create this only after an actual confirmed submission.
/// A saved choice or a desired request is never a delivery receipt.
nonisolated struct MovieNightReminderDeliveryReceipt: Codable, Equatable, Sendable {
    var schemaVersion: Int = 1
    let requestID: String
    let payload: MovieNightReminderPayload
    let confirmedAt: Date

    func matches(_ choice: MovieNightReminderChoice) -> Bool {
        schemaVersion == 1 && confirmedAt.timeIntervalSinceReferenceDate.isFinite
            && requestID == payload.requestID && payload.matches(choice)
    }

    static func decode(_ data: Data) throws -> Self {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              Set(object.keys) == Set(["schemaVersion", "requestID", "payload", "confirmedAt"]),
              let payloadObject = object["payload"] as? [String: Any] else {
            throw MovieNightReminderValueError.invalid
        }
        let payloadData = try JSONSerialization.data(withJSONObject: payloadObject)
        _ = try MovieNightReminderPayload.decode(payloadData)
        let value = try JSONDecoder().decode(Self.self, from: data)
        guard value.schemaVersion == 1, value.requestID == value.payload.requestID,
              value.confirmedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw MovieNightReminderValueError.invalid
        }
        return value
    }
}
