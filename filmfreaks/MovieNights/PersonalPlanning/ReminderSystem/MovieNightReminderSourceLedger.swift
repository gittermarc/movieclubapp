import Foundation

/// Compact personal scheduling signatures, never a second event collection.
/// No account identifier or runtime/request UUID is persisted as an identity.
nonisolated struct MovieNightReminderSourceCheckpoint: Codable, Equatable {
    let key: MovieNightReminderKey
    let choiceID: UUID
    let evidence: MovieNightReminderEvidence
    var routeSignature: String? = nil
}

nonisolated struct MovieNightReminderSourceLedgerValue: Codable, Equatable {
    var schemaVersion = 1
    var requiresFreshValidation = false
    var validatedKeys: [MovieNightReminderKey] = []
    var checkpoints: [MovieNightReminderSourceCheckpoint] = []

    func permits(_ key: MovieNightReminderKey) -> Bool {
        !requiresFreshValidation || validatedKeys.contains(key)
    }
}

@MainActor
final class MovieNightReminderSourceLedger {
    private let persistence: any MovieNightReminderPersistence

    init(persistence: any MovieNightReminderPersistence) { self.persistence = persistence }

    func read() throws -> MovieNightReminderSourceLedgerValue {
        guard let data = try persistence.load() else { return .init() }
        do {
            let value = try JSONDecoder().decode(MovieNightReminderSourceLedgerValue.self, from: data)
            let raw = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let raw, Set(raw.keys) == Set(["schemaVersion", "requiresFreshValidation", "validatedKeys", "checkpoints"]),
                  value.schemaVersion == 1,
                  Set(value.validatedKeys).count == value.validatedKeys.count,
                  value.validatedKeys.allSatisfy(\.isValid),
                  Set(value.checkpoints.map(\.key)).count == value.checkpoints.count,
                  let checkpoints = raw["checkpoints"] as? [[String: Any]],
                  let keys = raw["validatedKeys"] as? [[String: Any]] else {
                throw MovieNightReminderPersistenceError.unreadable
            }
            let keyFields: Set<String> = ["groupID", "memberID", "eventID"]
            guard keys.allSatisfy({ Set($0.keys) == keyFields }) else {
                throw MovieNightReminderPersistenceError.unreadable
            }
            for (checkpoint, object) in zip(value.checkpoints, checkpoints) {
                guard Set(object.keys).isSubset(of: ["key", "choiceID", "evidence", "routeSignature"]),
                      Set(["key", "choiceID", "evidence"]).isSubset(of: object.keys),
                      let key = object["key"] as? [String: Any], Set(key.keys) == keyFields,
                      let evidence = object["evidence"] as? [String: Any],
                      Set(evidence.keys).isSubset(of: ["schemaVersion", "state", "term", "message"]),
                      checkpoint.key.isValid else { throw MovieNightReminderPersistenceError.unreadable }
                if let term = evidence["term"] as? [String: Any],
                   !Set(term.keys).isSubset(of: MovieNightTermIdentity.keys) {
                    throw MovieNightReminderPersistenceError.unreadable
                }
                if let message = evidence["message"] as? [String: Any],
                   !Set(message.keys).isSubset(of: ["groupName", "memberName", "movieTitle", "note"]) {
                    throw MovieNightReminderPersistenceError.unreadable
                }
                try checkpoint.evidence.validate(key: checkpoint.key)
            }
            return value
        } catch { throw MovieNightReminderPersistenceError.unreadable }
    }

    func update(_ change: (inout MovieNightReminderSourceLedgerValue) -> Void) throws {
        var value = try read()
        let previous = value
        change(&value)
        guard value != previous else { return }
        value.validatedKeys.sort { $0.sortKey < $1.sortKey }
        value.checkpoints.sort { $0.key.sortKey < $1.key.sortKey }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(value)
        try persistence.save(data)
        guard try persistence.load() == data else { throw MovieNightReminderPersistenceError.verificationFailed }
    }

    func suspendForAccountChange() throws {
        try update { value in
            value.requiresFreshValidation = true
            value.validatedKeys.removeAll()
        }
    }
}
