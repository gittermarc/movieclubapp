import Foundation

/// The payload is deliberately opaque at the storage boundary. Unknown versions,
/// types, keys and even malformed strings survive without becoming empty votes.
nonisolated struct MovieNightPollPayload: Codable, Hashable, Sendable {
    private let original: MovieNightCompletionJSON

    init<T: Encodable>(_ value: T) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        original = .string(String(decoding: try encoder.encode(value), as: UTF8.self))
    }

    init(cloudString: String) { original = .string(cloudString) }
    init(quarantinedJSON: MovieNightCompletionJSON) { original = quarantinedJSON }
    init(from decoder: Decoder) throws { original = try MovieNightCompletionJSON(from: decoder) }
    func encode(to encoder: Encoder) throws { try original.encode(to: encoder) }

    var cloudString: String? {
        guard case .string(let value) = original else { return nil }
        return value
    }

    func decode<T: Decodable>(_ type: T.Type, keys: Set<String>) throws -> T {
        guard let cloudString, let data = cloudString.data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let version = object["schemaVersion"] as? Int, version == 1,
              Set(object.keys).isSubset(of: keys) else { throw MovieNightPollError.unreadable }
        if let options = object["options"] as? [[String: Any]] {
            for option in options where !Set(option.keys).isSubset(of: ["id", "utcMinute"]) {
                _ = option
                throw MovieNightPollError.unreadable
            }
        }
        if let answers = object["answers"] as? [[String: Any]] {
            for answer in answers where !Set(answer.keys).isSubset(of: ["optionID", "decision"]) {
                _ = answer
                throw MovieNightPollError.unreadable
            }
        }
        do { return try JSONDecoder().decode(type, from: data) }
        catch { throw MovieNightPollError.unreadable }
    }
}

nonisolated enum MovieNightPollError: Error, Equatable, LocalizedError {
    case invalidInput(String), conflict, permissionDenied, invalidContext, unreadable, storage

    var errorDescription: String? {
        switch self {
        case .invalidInput(let message): return message
        case .conflict: return "Die Abstimmung oder deine Antwort wurde inzwischen geändert. Bitte prüfe den aktuellen Stand."
        case .permissionDenied: return "Für diese Änderung besteht keine bestätigte Schreibberechtigung."
        case .invalidContext: return "Gruppe oder Profil ist nicht mehr aktuell. Bitte öffne die Aktion erneut."
        case .unreadable: return "Die Abstimmungsdaten sind beschädigt oder stammen aus einer neueren Appversion. Sie bleiben erhalten."
        case .storage: return "Die Änderung konnte nicht dauerhaft bestätigt werden. Bitte denselben Auftrag erneut prüfen."
        }
    }
}

nonisolated enum MovieNightPollLimits {
    static let maximumTitleCharacters = 80
    static let maximumNoteCharacters = 1000
    static let minimumOptions = 2
    static let maximumOptions = 12
}
