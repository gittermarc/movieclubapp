import Foundation

/// The optional event field is a JSON string. Keep the exact string even if its
/// JSON/version is unknown. Wrong JSON field types are also retained losslessly
/// as JSON values instead of failing the surrounding event or group decode.
nonisolated struct MovieNightCompletionPayload: Codable, Hashable, Sendable {
    private let original: MovieNightCompletionJSON

    init(_ completion: MovieNightCompletion) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        original = .string(String(decoding: try encoder.encode(completion), as: UTF8.self))
    }

    init(cloudString: String) { original = .string(cloudString) }
    init(quarantinedJSON: MovieNightCompletionJSON) { original = quarantinedJSON }

    init(from decoder: Decoder) throws {
        original = try MovieNightCompletionJSON(from: decoder)
    }

    func encode(to encoder: Encoder) throws { try original.encode(to: encoder) }

    var cloudString: String? {
        guard case .string(let value) = original else { return nil }
        return value
    }

    func value(eventID: UUID, groupID: String) throws -> MovieNightCompletion {
        guard let cloudString else { throw MovieNightCompletionError.invalidPayload }
        let data = Data(cloudString.utf8)
        // Diagnose an unknown version separately from a damaged known version.
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let version = object["schemaVersion"] as? Int, version != 1 {
            throw MovieNightCompletionError.unsupportedVersion
        }
        let value: MovieNightCompletion
        do { value = try JSONDecoder().decode(MovieNightCompletion.self, from: data) }
        catch { throw MovieNightCompletionError.invalidPayload }
        try value.validate(eventID: eventID, groupID: groupID)
        return value
    }

    func isSame(as other: Self, eventID: UUID, groupID: String) -> Bool {
        if self == other { return true }
        guard let lhs = try? value(eventID: eventID, groupID: groupID),
              let rhs = try? other.value(eventID: eventID, groupID: groupID) else { return false }
        return lhs == rhs
    }
}

/// Used only to quarantine a wrongly typed optional completion field. Decimal
/// avoids rounding arbitrary integer values while retaining their JSON meaning.
nonisolated indirect enum MovieNightCompletionJSON: Codable, Hashable, Sendable {
    case object([String: Self]), array([Self]), string(String), number(Decimal), bool(Bool), null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode(Decimal.self) { self = .number(v) }
        else if let v = try? c.decode([String: Self].self) { self = .object(v) }
        else { self = .array(try c.decode([Self].self)) }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .object(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .bool(let v): try c.encode(v)
        case .null: try c.encodeNil()
        }
    }
}
