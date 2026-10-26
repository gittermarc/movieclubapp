import Foundation

extension MovieNightCloudDirtyJournal {
    func recordFinalization(_ plan: MovieNightPollFinalizationPlan, token: UUID,
        activity: MovieNightActivityEvent? = nil) throws -> MovieNightCloudDirtyJournalEntry {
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
        if let activity {
            guard plan.isFilm, activity.id == plan.operationID,
                  activity.groupId == plan.groupID, activity.eventId == plan.resultEvent.id,
                  activity.actorUserId == plan.actorID else { throw MovieNightPollError.unreadable }
            if let prior = entries.first(where: { $0.recordType == .activity && $0.recordId == activity.id.uuidString }) {
                guard prior.operation == .save, prior.activity == activity else { throw MovieNightPollError.conflict }
            }
            let activityEntry = MovieNightCloudDirtyJournalEntry(groupId: plan.groupID,
                recordType: .activity, recordId: activity.id.uuidString, operation: .save,
                token: token, updatedAt: activity.createdAt, event: nil, response: nil,
                responseEventId: nil, responseUserId: nil, activity: activity, preset: nil)
            entries.removeAll { $0.recordType == .activity && $0.recordId == activity.id.uuidString }
            entries.append(activityEntry)
        }
        try writeConfirmed(entries, groupId: plan.groupID)
        return entry
    }
}
