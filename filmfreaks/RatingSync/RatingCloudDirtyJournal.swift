import Foundation

nonisolated enum RatingJournalError: Error, Equatable {
    case unsupportedVersion(Int)
    case groupMismatch
    case duplicateKey
    case duplicateMutationID
    case invalidRetryState
    case serverIdentityMismatch
    case mutationIDReused
}

/// Synchronous on MainActor so a durable read-modify-write never suspends between generations.
/// Damaged/unknown files throw and are left intact. There is intentionally no automatic reset.
@MainActor
final class RatingCloudDirtyJournal: RatingMutationJournaling {
    static let shared = RatingCloudDirtyJournal(rootURL: GroupScopedStorage.applicationSupportRootURL())

    private let rootURL: URL
    private let fileSystem: any RatingJournalFileSystem
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(rootURL: URL, fileSystem: (any RatingJournalFileSystem)? = nil) {
        self.rootURL = rootURL
        if let fileSystem {
            self.fileSystem = fileSystem
        } else {
            self.fileSystem = FoundationRatingJournalFileSystem()
        }
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.sortedKeys]
        self.decoder = JSONDecoder()
    }

    func entries(groupId: String?) throws -> [RatingJournalEntry] {
        let groupId = normalizedGroupId(groupId)
        let url = journalURL(groupId: groupId)
        guard try fileSystem.fileExists(at: url) else { return [] }
        let payload = try decoder.decode(Payload.self, from: fileSystem.read(at: url))
        guard payload.version == 1 else { throw RatingJournalError.unsupportedVersion(payload.version) }
        guard payload.groupId == groupId else { throw RatingJournalError.groupMismatch }
        try validate(payload.entries, groupId: groupId)
        return sorted(payload.entries)
    }

    func upsert(_ entry: RatingJournalEntry) throws {
        let groupId = entry.mutation.key.groupId
        var current = try entries(groupId: groupId)
        if let existing = current.first(where: { $0.mutation.id == entry.mutation.id }),
           existing.mutation != entry.mutation {
            throw RatingJournalError.mutationIDReused
        }
        current.removeAll { $0.mutation.key == entry.mutation.key }
        current.append(entry)
        try write(current, groupId: groupId)
    }

    @discardableResult
    func remove(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        let current = try entries(groupId: key.groupId)
        let retained = current.filter { $0.mutation.key != key || $0.mutation.id != matchingMutationID }
        guard retained.count != current.count else { return false }
        try write(retained, groupId: key.groupId)
        return true
    }

    func journalURL(groupId: String?) -> URL {
        let groupId = normalizedGroupId(groupId)
        return GroupScopedStorage.groupJSONFileURL(
            root: rootURL,
            groupId: groupId,
            // The existing folder "default" also permits a literal legacy group of that name.
            fileName: groupId == nil ? "rating_cloud_dirty_journal.default.json" : "rating_cloud_dirty_journal.json"
        )
    }

    private func write(_ entries: [RatingJournalEntry], groupId: String?) throws {
        try validate(entries, groupId: groupId)
        let payload = Payload(version: 1, groupId: groupId, entries: sorted(entries))
        let data = try encoder.encode(payload)
        // Persist empty snapshots too: acknowledgement remains one atomic file replacement.
        try fileSystem.writeAtomically(data, to: journalURL(groupId: groupId))
    }

    private func validate(_ entries: [RatingJournalEntry], groupId: String?) throws {
        var keys = Set<RatingMutationKey>()
        var mutationIDs = Set<UUID>()
        for entry in entries {
            try entry.mutation.validate()
            guard entry.mutation.key.groupId == groupId else { throw RatingJournalError.groupMismatch }
            guard keys.insert(entry.mutation.key).inserted else { throw RatingJournalError.duplicateKey }
            guard mutationIDs.insert(entry.mutation.id).inserted else { throw RatingJournalError.duplicateMutationID }
            guard entry.attempts >= 0,
                  entry.nextAttemptAt?.timeIntervalSinceReferenceDate.isFinite != false else {
                throw RatingJournalError.invalidRetryState
            }
            if let serverRating = entry.serverRating {
                guard serverRating.reviewerId == entry.mutation.key.reviewerId else {
                    throw RatingJournalError.serverIdentityMismatch
                }
            }
        }
    }

    private func sorted(_ entries: [RatingJournalEntry]) -> [RatingJournalEntry] {
        entries.sorted {
            if $0.mutation.createdAt == $1.mutation.createdAt {
                return $0.mutation.id.uuidString < $1.mutation.id.uuidString
            }
            return $0.mutation.createdAt < $1.mutation.createdAt
        }
    }

    private func normalizedGroupId(_ groupId: String?) -> String? {
        let trimmed = groupId?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }

    private nonisolated struct Payload: Codable {
        let version: Int
        let groupId: String?
        let entries: [RatingJournalEntry]
    }
}
