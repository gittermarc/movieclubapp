import Foundation

/// URL-safe Base64 has no dot, so separators cannot alias group components.
/// UUIDs are canonical lowercase. Group identity is never normalized.
nonisolated enum MovieNightPollIdentity {
    static func pollRecordName(groupID: String, pollID: UUID) -> String {
        "mnp1." + encode(groupID) + "." + pollID.uuidString.lowercased()
    }

    static func ballotRecordName(groupID: String, pollID: UUID, memberID: UUID) -> String {
        "mnb1." + encode(groupID) + "." + pollID.uuidString.lowercased() + "." + memberID.uuidString.lowercased()
    }

    static func parsePollRecordName(_ name: String) -> (groupID: String, pollID: UUID)? {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0] == "mnp1", let group = decode(String(parts[1])),
              !group.isEmpty, let poll = UUID(uuidString: String(parts[2])),
              pollRecordName(groupID: group, pollID: poll) == name else { return nil }
        return (group, poll)
    }

    static func parseBallotRecordName(_ name: String) -> (groupID: String, pollID: UUID, memberID: UUID)? {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4, parts[0] == "mnb1", let group = decode(String(parts[1])),
              !group.isEmpty, let poll = UUID(uuidString: String(parts[2])),
              let member = UUID(uuidString: String(parts[3])),
              ballotRecordName(groupID: group, pollID: poll, memberID: member) == name else { return nil }
        return (group, poll, member)
    }

    private static func encode(_ value: String) -> String {
        Data(value.utf8).base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    private static func decode(_ value: String) -> String? {
        let raw = value.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        let padded = raw + String(repeating: "=", count: (4 - raw.count % 4) % 4)
        guard let data = Data(base64Encoded: padded), let text = String(data: data, encoding: .utf8),
              encode(text) == value else { return nil }
        return text
    }
}
