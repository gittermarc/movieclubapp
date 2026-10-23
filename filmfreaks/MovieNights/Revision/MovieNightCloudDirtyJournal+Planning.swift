import Foundation

extension MovieNightCloudDirtyJournal {
    func recordPlanningEvents(_ records: [MovieNightPlanningRecord], token: UUID) throws -> MovieNightCloudDirtyJournalEntry {
        guard let last = records.last, let event = last.event,
              records.allSatisfy({ $0.event != nil && $0.groupID == last.groupID && $0.eventID == last.eventID }) else {
            throw MovieNightPlanningError.unreadable
        }
        for record in records { try record.validate() }
        var entries = try entriesConfirmed(groupId: last.groupID)
        let previous = entries.first { $0.recordType == .event && $0.recordId == event.id.uuidString }
        var combined = previous?.planningRecords ?? []
        for record in records {
            if let index = combined.firstIndex(where: { $0.id == record.id }) {
                let existing = combined[index]
                guard existing.command == record.command else { throw MovieNightPlanningError.conflict }
                if record.sourceRemoved == true { combined[index].sourceRemoved = true }
            } else { combined.append(record) }
        }
        var finalEvent = event
        if let pendingEvent = previous?.event {
            finalEvent = try MovieNightCompletionMerge.preserving(pendingEvent, in: finalEvent)
        }
        var entry = eventSaveEntry(finalEvent, groupId: last.groupID, token: token, updatedAt: Date())
        entry.planningRecords = combined
        entry.planningCreation = previous?.planningCreation
        entries.removeAll { $0.recordType == .event && $0.recordId == event.id.uuidString }
        entries.append(entry)
        try writeConfirmed(entries, groupId: last.groupID)
        return entry
    }

    func recordPlanningResponse(_ record: MovieNightPlanningRecord, token: UUID) throws -> MovieNightCloudDirtyJournalEntry {
        try record.validate()
        guard let response = record.response else { throw MovieNightPlanningError.unreadable }
        var entries = try entriesConfirmed(groupId: record.groupID)
        var entry = MovieNightCloudDirtyJournalEntry(groupId: record.groupID, recordType: .response,
            recordId: response.id, operation: .save, token: token, updatedAt: Date(), event: nil,
            response: response, responseEventId: response.eventId, responseUserId: response.userId, activity: nil, preset: nil)
        // Earlier answers to the same user/event are superseded by this answer;
        // the single ACK confirms that exact prefix, not a later pending answer.
        entry.planningRecords = (entries.first { $0.recordType == .response && $0.recordId == response.id }?.planningRecords ?? [])
            .filter { $0.id != record.id } + [record]
        entries.removeAll { $0.recordType == .response && $0.recordId == response.id }
        entries.append(entry)
        try writeConfirmed(entries, groupId: record.groupID)
        return entry
    }
}
