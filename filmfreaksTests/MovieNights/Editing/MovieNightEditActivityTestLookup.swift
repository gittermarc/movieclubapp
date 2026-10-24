import Foundation
@testable import filmfreaks

/// Concrete, nonthrowing loops avoid generic rethrows predicate specialization
/// at the affected Swift-Testing call sites. Order and matching rules are unchanged.
@MainActor
enum MovieNightEditActivityTestLookup {
    static func activities(for operationID: UUID, in values: [MovieNightActivityEvent]) -> [MovieNightActivityEvent] {
        var matches: [MovieNightActivityEvent] = []
        for value in values {
            if value.id == operationID { matches.append(value) }
        }
        return matches
    }

    /// Ordinary standalone activity entries only; planning has its own receipt lookup.
    static func journalActivity(for operationID: UUID, in entries: [MovieNightCloudDirtyJournalEntry]) -> MovieNightActivityEvent? {
        for entry in entries {
            if let activity = entry.activity, activity.id == operationID { return activity }
        }
        return nil
    }

    static func eventEntry(for eventID: UUID, groupID: String,
                           in entries: [MovieNightCloudDirtyJournalEntry]) -> MovieNightCloudDirtyJournalEntry? {
        for entry in entries {
            if entry.groupId == groupID && entry.recordType == .event && entry.operation == .save
                && entry.recordId == eventID.uuidString { return entry }
        }
        return nil
    }

    /// Planning activity belongs to its durable event receipt, not to a second
    /// standalone activity entry. Do not fall back across record kinds or scopes.
    static func planningRecord(for operationID: UUID, groupID: String, eventID: UUID,
                               in entries: [MovieNightCloudDirtyJournalEntry]) -> MovieNightPlanningRecord? {
        guard let entry = eventEntry(for: eventID, groupID: groupID, in: entries) else { return nil }
        for record in entry.planningRecords ?? [] {
            if record.id == operationID && record.groupID == groupID && record.eventID == eventID { return record }
        }
        return nil
    }

    static func journalContainsOperation(_ operationID: UUID, in entries: [MovieNightCloudDirtyJournalEntry]) -> Bool {
        for entry in entries {
            for record in entry.planningRecords ?? [] {
                if record.id == operationID { return true }
            }
        }
        return false
    }

    static func containsPendingOperation(_ operationID: UUID, in records: [MovieNightPlanningRecord]) -> Bool {
        for record in records {
            if record.id == operationID && record.cloudPending { return true }
        }
        return false
    }
}
