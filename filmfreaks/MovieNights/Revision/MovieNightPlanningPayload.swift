import Foundation

/// Opaque optional JSON string. Unknown versions and wrongly typed JSON survive
/// reads and snapshots verbatim and never authorize a mutation.
nonisolated struct MovieNightPlanningPayload: Codable, Hashable, Sendable {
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

    func decode<T: Decodable>(_ type: T.Type, keys: Set<String>, expectedVersion: Int = 1) throws -> T {
        guard let cloudString, let data = cloudString.data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let version = object["schemaVersion"] as? Int, version == expectedVersion,
              Set(object.keys).isSubset(of: keys) else { throw MovieNightPlanningError.unreadable }
        if let term = object["term"] as? [String: Any],
           !Set(term.keys).isSubset(of: MovieNightTermIdentity.keys) { throw MovieNightPlanningError.unreadable }
        do { return try JSONDecoder().decode(type, from: data) }
        catch { throw MovieNightPlanningError.unreadable }
    }
}
