import Foundation

/// Version one requires a groupID key even for the local (null) scope.
/// A lost group binding must never route an archive to the local profile.
nonisolated struct MovieFeedbackDocument: Codable {
    private nonisolated struct Header: Decodable { let version: Int }
    private nonisolated enum CodingKeys: String, CodingKey { case version, groupID, memberID, entries }

    private let version: Int
    private let groupID: String?
    private let memberID: UUID
    private let entries: [MovieFeedbackEntry]

    init(scope: MovieFeedbackScope, entries: [MovieFeedbackEntry]) throws {
        guard Self.valid(entries) else { throw MovieFeedbackError.invalidEntry }
        version = 1
        groupID = scope.groupID
        memberID = scope.memberID
        self.entries = entries.sorted { $0.movieID < $1.movieID }
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = try values.decode(Int.self, forKey: .version)
        groupID = try values.decode(String?.self, forKey: .groupID)
        memberID = try values.decode(UUID.self, forKey: .memberID)
        entries = try values.decode([MovieFeedbackEntry].self, forKey: .entries)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(version, forKey: .version)
        try values.encode(groupID, forKey: .groupID)
        try values.encode(memberID, forKey: .memberID)
        try values.encode(entries, forKey: .entries)
    }

    func data() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    static func read(_ data: Data, for scope: MovieFeedbackScope) throws -> MovieFeedbackSnapshot {
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data), header.version > 0 else {
            throw MovieFeedbackError.corrupt
        }
        guard header.version == 1 else { throw MovieFeedbackError.unsupportedVersion(header.version) }
        guard let document = try? decoder.decode(Self.self, from: data) else { throw MovieFeedbackError.corrupt }
        guard document.memberID == scope.memberID, document.groupID == scope.groupID else {
            throw MovieFeedbackError.identityMismatch
        }
        guard valid(document.entries) else { throw MovieFeedbackError.corrupt }
        return MovieFeedbackSnapshot(entries: document.entries, exists: true)
    }

    private static func valid(_ entries: [MovieFeedbackEntry]) -> Bool {
        var movies = Set<Int>()
        var changes = Set<UUID>()
        for entry in entries {
            guard entry.movieID > 0, movies.insert(entry.movieID).inserted,
                  changes.insert(entry.changeID).inserted,
                  entry == MovieFeedbackEntry(movieID: entry.movieID, changeID: entry.changeID,
                                             title: entry.title, year: entry.year) else { return false }
        }
        return true
    }
}
