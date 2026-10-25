import Foundation

extension MovieNightCloudDirtyJournal {
    /// Every accepted own replacement remains an ordered CAS step, including
    /// withdrawal. Answers are never unioned and a withdrawal is never deleted.
    func recordPolls(_ records: [MovieNightPollRecord], token: UUID) throws -> MovieNightCloudDirtyJournalEntry {
        guard let first = records.first else { throw MovieNightPollError.unreadable }
        let key = try MovieNightPollQueueKey(record: first)
        for record in records {
            try record.validate()
            guard try MovieNightPollQueueKey(record: record) == key else { throw MovieNightPollError.unreadable }
        }
        var entries = try entriesConfirmed(groupId: key.groupID)
        let previous = entries.first { $0.recordType == key.recordType && $0.recordId == key.recordID }
        var chain = previous?.pollRecords ?? []
        for record in records {
            if let index = chain.firstIndex(where: { $0.id == record.id }) {
                guard chain[index].command == record.command, chain[index].actorID == record.actorID else {
                    throw MovieNightPollError.conflict
                }
                if record.sourceRemoved == true { chain[index].sourceRemoved = true }
            } else { chain.append(record) }
        }
        let entry = MovieNightCloudDirtyJournalEntry(groupId: key.groupID, recordType: key.recordType,
            recordId: key.recordID, operation: .save, token: token, updatedAt: Date(), event: nil,
            response: nil, responseEventId: nil, responseUserId: nil, activity: nil, preset: nil,
            pollRecords: chain)
        entries.removeAll { $0.recordType == key.recordType && $0.recordId == key.recordID }
        entries.append(entry)
        try writeConfirmed(entries, groupId: key.groupID)
        return entry
    }
}
