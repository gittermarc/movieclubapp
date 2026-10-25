import CloudKit
import Foundation

@MainActor
struct MovieNightEventCloudWriter {
    let access: any MovieNightEventRecordAccess

    func save(_ event: MovieNightEvent, groupID: String, recordID: CKRecord.ID,
              parent: CKRecord.Reference?) async throws {
        guard event.groupId == groupID, recordID.recordName == event.id.uuidString else {
            throw MovieNightCompletionError.invalidPayload
        }
        if event.planningPayload != nil { _ = try event.termIdentity() }
        let existing = try await access.fetch(recordID)
        let record = existing?.record ?? CKRecord(recordType: "MovieNightEvent", recordID: recordID)
        guard record.recordType == "MovieNightEvent",
              (record["groupId"] as? String).map({ $0 == groupID }) ?? true else {
            throw MovieNightCompletionError.invalidPayload
        }
        if MovieNightCloudPlanningField.decode(record, key: MovieNightCloudPlanningField.event) != nil
            || MovieNightCloudSchedulingField.decode(record) != nil {
            var server = try MovieNightPlanningRecordCodec.event(record, groupID: groupID)
            var incoming = event
            // Completion may be attached only to its unchanged planning base.
            server.completionPayload = nil
            incoming.completionPayload = nil
            guard try MovieNightEventChange.matches(server, incoming) else { throw MovieNightPlanningError.conflict }
        }
        try MovieNightCloudCompletionField.apply(event, to: record)
        try MovieNightCloudSchedulingField.apply(event.schedulingPayload, to: record)
        applyOrdinaryFields(event, to: record)
        if let payload = event.planningPayload?.cloudString {
            record[MovieNightCloudPlanningField.event] = payload as CKRecordValue
        }
        if let parent { record.parent = parent }
        try await access.save(record, expectedVersion: existing?.version)
    }

    func applyOrdinaryFields(_ event: MovieNightEvent, to record: CKRecord) {
        let groupID = event.groupId
        record["groupId"] = groupID as CKRecordValue
        record["proposedStart"] = event.proposedStart as CKRecordValue
        record["createdAt"] = event.createdAt as CKRecordValue
        record["updatedAt"] = event.updatedAt as CKRecordValue
        record["proposerUserId"] = event.proposerUserId.uuidString as CKRecordValue
        record["proposerName"] = event.proposerName as CKRecordValue
        applyMovie(event.suggestedMovie, to: record)
        record["note"] = event.note as CKRecordValue?
        record["status"] = event.status.rawValue as CKRecordValue
        if let payload = event.planningPayload?.cloudString { record[MovieNightCloudPlanningField.event] = payload as CKRecordValue }
        if let payload = event.schedulingPayload?.cloudString { record[MovieNightCloudSchedulingField.name] = payload as CKRecordValue }
    }

    func applyMovie(_ movie: MovieNightMovieRef?, to record: CKRecord) {
        record["movieId"] = movie?.movieId.uuidString as CKRecordValue?
        record["movieTitle"] = movie?.title as CKRecordValue?
        record["movieYear"] = movie?.year as CKRecordValue?
        record["moviePosterPath"] = movie?.posterPath as CKRecordValue?
        record["movieTmdbId"] = movie?.tmdbId.map { NSNumber(value: $0) } as CKRecordValue?
    }
}
