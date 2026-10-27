import Foundation

/// Strictly versioned local envelope. Unknown fields are preserved by refusing
/// the transaction, rather than decoding them away and overwriting the source.
nonisolated struct MovieNightReminderSnapshot: Codable {
    var schemaVersion: Int = 1
    var choices: [MovieNightReminderChoice] = []
    var operations: [MovieNightReminderAcceptance] = []

    static func read(_ data: Data?) throws -> Self {
        guard let data else { return Self() }
        do {
            let root = try object(JSONSerialization.jsonObject(with: data),
                keys: ["schemaVersion", "choices", "operations"])
            guard let choices = root["choices"] as? [[String: Any]],
                  let operations = root["operations"] as? [[String: Any]] else {
                throw MovieNightReminderPersistenceError.unreadable
            }
            for choice in choices { try validateChoiceObject(choice) }
            for operation in operations {
                let receipt = try object(operation,
                    keys: ["schemaVersion", "command", "choiceID", "generation", "acceptedAt"])
                let command = try object(receipt["command"], keys: ["operationID", "key", "leadTime"])
                _ = try object(command["key"], keys: ["groupID", "memberID", "eventID"])
            }
            let snapshot = try JSONDecoder().decode(Self.self, from: data)
            try snapshot.validate()
            return snapshot
        } catch {
            throw MovieNightReminderPersistenceError.unreadable
        }
    }

    func validate() throws {
        guard schemaVersion == 1, Set(choices.map(\.key)).count == choices.count,
              Set(operations.map { $0.command.operationID }).count == operations.count else {
            throw MovieNightReminderPersistenceError.unreadable
        }
        for choice in choices { try choice.validate() }
        let choicesByKey = Dictionary(uniqueKeysWithValues: choices.map { ($0.key, $0) })
        let origins = Dictionary(uniqueKeysWithValues: operations.map { ($0.command.operationID, $0) })
        for choice in choices {
            guard let origin = origins[choice.choiceID], origin.command.key == choice.key,
                  origin.choiceID == choice.choiceID,
                  origin.command.leadTime == choice.leadTime else {
                throw MovieNightReminderPersistenceError.unreadable
            }
        }
        for operation in operations {
            try operation.validate()
            guard let choice = choicesByKey[operation.command.key],
                  operation.generation <= choice.generation,
                  let origin = origins[operation.choiceID],
                  origin.choiceID == operation.choiceID,
                  origin.command.key == operation.command.key,
                  origin.command.leadTime == operation.command.leadTime,
                  origin.generation <= operation.generation else {
                throw MovieNightReminderPersistenceError.unreadable
            }
        }
    }

    func encoded() throws -> Data {
        try validate()
        var ordered = self
        ordered.choices.sort { $0.key.sortKey < $1.key.sortKey }
        ordered.operations.sort { $0.command.operationID.uuidString < $1.command.operationID.uuidString }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(ordered)
    }

    private static func validateChoiceObject(_ value: [String: Any]) throws {
        let choice = try object(value, keys: ["schemaVersion", "key", "choiceID", "leadTime",
            "generation", "memberName", "changedAt", "endReason", "evidence"])
        _ = try object(choice["key"], keys: ["groupID", "memberID", "eventID"])
        if let evidence = choice["evidence"], !(evidence is NSNull) {
            let proof = try object(evidence, keys: ["schemaVersion", "state", "term", "message"])
            if let term = proof["term"], !(term is NSNull) {
                _ = try object(term, keys: MovieNightTermIdentity.keys)
            }
            if let message = proof["message"], !(message is NSNull) {
                _ = try object(message, keys: ["groupName", "memberName", "movieTitle", "note"])
            }
        }
    }

    private static func object(_ value: Any?, keys: Set<String>) throws -> [String: Any] {
        guard let value = value as? [String: Any], Set(value.keys).isSubset(of: keys) else {
            throw MovieNightReminderPersistenceError.unreadable
        }
        return value
    }
}
