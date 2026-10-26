import Foundation

extension MovieNightCloudDirtyJournal {
    func recordFinalization(_ plan: MovieNightPollFinalizationPlan, token: UUID) throws -> MovieNightCloudDirtyJournalEntry {
        try plan.validate()
        var entries = try entriesConfirmed(groupId: plan.groupID)
        if let previous = entries.first(where: { $0.recordType == .event && $0.recordId == plan.resultEvent.id.uuidString }) {
            guard previous.operation == .save, previous.finalizationPlan == plan,
                  previous.event == plan.resultEvent else { throw MovieNightPollError.conflict }
        }
        var entry = eventSaveEntry(plan.resultEvent, groupId: plan.groupID, token: token, updatedAt: plan.requestedAt)
        entry.finalizationPlan = plan
        entries.removeAll { $0.recordType == .event && $0.recordId == plan.resultEvent.id.uuidString }
        entries.append(entry)
        try writeConfirmed(entries, groupId: plan.groupID)
        return entry
    }
}
