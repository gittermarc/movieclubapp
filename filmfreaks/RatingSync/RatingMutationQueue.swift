import Foundation

/// In-memory projection only. The coordinator commits the journal before changing this state.
nonisolated struct RatingMutationQueue {
    private(set) var entriesByKey: [RatingMutationKey: RatingJournalEntry] = [:]

    mutating func put(_ entry: RatingJournalEntry) {
        entriesByKey[entry.mutation.key] = entry
    }

    func contains(_ mutation: RatingCloudMutation) -> Bool {
        entriesByKey[mutation.key]?.mutation.id == mutation.id
    }

    @discardableResult
    mutating func remove(_ mutation: RatingCloudMutation) -> Bool {
        guard contains(mutation) else { return false }
        entriesByKey.removeValue(forKey: mutation.key)
        return true
    }

    mutating func restore(_ entries: [RatingJournalEntry], groupId: String?) {
        let group = normalizedGroupId(groupId)
        entriesByKey = entriesByKey.filter { $0.key.groupId != group }
        for entry in entries { put(entry) }
    }

    func entries(groupId: String?) -> [RatingJournalEntry] {
        let group = normalizedGroupId(groupId)
        return entriesByKey.values.filter { $0.mutation.key.groupId == group }.sorted(by: ordered)
    }

    func ready(at date: Date, excluding keys: Set<RatingMutationKey>) -> [RatingJournalEntry] {
        entriesByKey.values.filter {
            $0.block == nil && !keys.contains($0.mutation.key) && ($0.nextAttemptAt ?? .distantPast) <= date
        }.sorted(by: ordered)
    }

    private func ordered(_ lhs: RatingJournalEntry, _ rhs: RatingJournalEntry) -> Bool {
        if lhs.mutation.createdAt != rhs.mutation.createdAt {
            return lhs.mutation.createdAt < rhs.mutation.createdAt
        }
        return lhs.mutation.id.uuidString < rhs.mutation.id.uuidString
    }

    private func normalizedGroupId(_ groupId: String?) -> String? {
        let trimmed = groupId?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }
}
