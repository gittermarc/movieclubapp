import CloudKit
import Foundation

extension MovieNightEventCloudWriter {
    /// One fetch and one conditional patch. The business baseline predates this
    /// fetch; a fresh change tag by itself cannot authorize a stale user intent.
    func savePlanning(_ records: [MovieNightPlanningRecord], finalEvent: MovieNightEvent,
                      creation: MovieNightEvent?, recordID: CKRecord.ID, parent: CKRecord.Reference?,
                      isCurrent: @escaping @MainActor () -> Bool = { true }) async throws {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
        guard !records.isEmpty, records.allSatisfy({ $0.eventID == finalEvent.id && $0.groupID == finalEvent.groupId }),
              recordID.recordName == finalEvent.id.uuidString else { throw MovieNightPlanningError.unreadable }
        for record in records { try record.validate() }
        let fetched = try await access.fetch(recordID)
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
        let record: CKRecord
        var current: MovieNightEvent
        if let fetched {
            record = fetched.record
            current = try MovieNightPlanningRecordCodec.event(record, groupID: finalEvent.groupId)
        } else {
            guard let creation, creation.id == finalEvent.id, creation.groupId == finalEvent.groupId,
                  case .change(let first) = records[0].command,
                  try MovieNightEventChange.matches(creation, first.baseline) else { throw MovieNightPlanningError.conflict }
            record = CKRecord(recordType: "MovieNightEvent", recordID: recordID)
            current = creation
            try MovieNightCloudSchedulingField.apply(creation.schedulingPayload, to: record)
            applyOrdinaryFields(creation, to: record)
        }
        // A lost ACK after a completed chain is a read-confirmed repetition.
        if current.completionPayload != nil {
            guard let finalPayload = finalEvent.completionPayload,
                  current.completionPayload?.isSame(as: finalPayload, eventID: current.id, groupID: current.groupId) == true,
                  try MovieNightEventChange.matches(current, finalEvent) else { throw MovieNightPlanningError.conflict }
            return
        }
        let original = current
        var startIndex = 0
        for (index, entry) in records.enumerated() {
            if let result = entry.event, try MovieNightEventChange.matches(current, result) { startIndex = index + 1 }
        }
        for entry in records.dropFirst(startIndex) {
            guard case .change(let change) = entry.command else { throw MovieNightPlanningError.unreadable }
            current = try change.apply(to: current, actorID: entry.actorID)
        }
        var expected = finalEvent
        expected.completionPayload = nil
        guard try MovieNightEventChange.matches(current, expected) else { throw MovieNightPlanningError.conflict }
        if fetched != nil, current == original, finalEvent.completionPayload == nil { return }
        try applyPlanningDifference(from: original, to: current, record: record)
        try MovieNightCloudCompletionField.apply(finalEvent, to: record)
        if finalEvent.completionPayload != nil { record["updatedAt"] = finalEvent.updatedAt as CKRecordValue }
        if let parent { record.parent = parent }
        try await access.save(record, expectedVersion: fetched?.version)
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
    }

    private func applyPlanningDifference(from before: MovieNightEvent, to after: MovieNightEvent, record: CKRecord) throws {
        if before.proposedStart != after.proposedStart { record["proposedStart"] = after.proposedStart as CKRecordValue }
        if before.note != after.note { record["note"] = after.note as CKRecordValue? }
        if before.status != after.status { record["status"] = after.status.rawValue as CKRecordValue }
        if before.suggestedMovie != after.suggestedMovie { applyMovie(after.suggestedMovie, to: record) }
        if before.planningPayload != after.planningPayload, let payload = after.planningPayload?.cloudString {
            record[MovieNightCloudPlanningField.event] = payload as CKRecordValue
        }
        if before.schedulingPayload != after.schedulingPayload {
            // Establish/release/move/cancel are typed baseline-checked patches.
            // A released marker removes the fact without losing the operation.
            try MovieNightCloudSchedulingField.apply(after.schedulingPayload, to: record)
            if after.schedulingPayload == nil { record[MovieNightCloudSchedulingField.name] = nil }
        }
        record["updatedAt"] = after.updatedAt as CKRecordValue
    }
}
