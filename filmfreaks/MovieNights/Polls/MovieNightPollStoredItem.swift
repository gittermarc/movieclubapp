import Foundation

/// Local quarantine keeps a malformed envelope beside its readable neighbours.
/// Raw payload strings and JSON values are retained rather than defaulted away.
nonisolated struct MovieNightPollStoredIssue: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable { case poll, ballot, receipt }
    let kind: Kind
    let groupID: String?
    let raw: MovieNightCompletionJSON

    private var target: [String: MovieNightCompletionJSON]? {
        guard case .object(let object) = raw else { return nil }
        if kind != .receipt { return object }
        guard case .object(let command)? = object["command"],
              case .object(let mutation)? = command["mutation"] else { return nil }
        for (key, nestedKey) in [("create", "_0"), ("update", "baseline"), ("ballot", "poll")] {
            if case .object(let value)? = mutation[key], case .object(let target)? = value[nestedKey] { return target }
        }
        return nil
    }

    func blocks(groupID requestedGroup: String, pollID: UUID) -> Bool {
        let target = target
        let parsedGroup: String?
        if let groupID { parsedGroup = groupID }
        else if case .string(let value)? = target?["groupId"] { parsedGroup = value }
        else { parsedGroup = nil }
        guard parsedGroup == nil || parsedGroup == requestedGroup else { return false }
        let identityKey = kind == .ballot ? "pollID" : "id"
        guard case .string(let value)? = target?[identityKey], let parsedID = UUID(uuidString: value) else { return true }
        return parsedID == pollID
    }
}

nonisolated struct MovieNightPollStoredItem<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    let value: Value?
    let raw: MovieNightCompletionJSON

    init(_ value: Value) {
        self.value = value
        self.raw = .null
    }

    init(raw: MovieNightCompletionJSON) {
        self.value = nil
        self.raw = raw
    }

    init(from decoder: Decoder) throws {
        self.raw = try MovieNightCompletionJSON(from: decoder)
        self.value = try? Value(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        if let value { try value.encode(to: encoder) }
        else { try raw.encode(to: encoder) }
    }
}
