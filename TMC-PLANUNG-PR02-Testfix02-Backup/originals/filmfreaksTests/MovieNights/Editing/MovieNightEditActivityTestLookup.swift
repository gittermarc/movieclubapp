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

    static func journalActivity(for operationID: UUID, in entries: [MovieNightCloudDirtyJournalEntry]) -> MovieNightActivityEvent? {
        for entry in entries {
            if let activity = entry.activity, activity.id == operationID { return activity }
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
