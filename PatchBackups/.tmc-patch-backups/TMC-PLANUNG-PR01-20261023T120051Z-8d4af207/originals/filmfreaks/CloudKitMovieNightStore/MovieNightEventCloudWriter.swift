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
        let existing = try await access.fetch(recordID)
        let record = existing?.record ?? CKRecord(recordType: "MovieNightEvent", recordID: recordID)
        guard record.recordType == "MovieNightEvent",
              (record["groupId"] as? String).map({ $0 == groupID }) ?? true else {
            throw MovieNightCompletionError.invalidPayload
        }
        try MovieNightCloudCompletionField.apply(event, to: record)
        record["groupId"] = groupID as CKRecordValue
        record["proposedStart"] = event.proposedStart as CKRecordValue
        record["createdAt"] = event.createdAt as CKRecordValue
        record["updatedAt"] = event.updatedAt as CKRecordValue
        record["proposerUserId"] = event.proposerUserId.uuidString as CKRecordValue
        record["proposerName"] = event.proposerName as CKRecordValue
        record["movieId"] = event.suggestedMovie?.movieId.uuidString as CKRecordValue?
        record["movieTitle"] = event.suggestedMovie?.title as CKRecordValue?
        record["movieYear"] = event.suggestedMovie?.year as CKRecordValue?
        record["moviePosterPath"] = event.suggestedMovie?.posterPath as CKRecordValue?
        record["movieTmdbId"] = event.suggestedMovie?.tmdbId.map { NSNumber(value: $0) } as CKRecordValue?
        record["note"] = event.note as CKRecordValue?
        record["status"] = event.status.rawValue as CKRecordValue
        if let parent { record.parent = parent }
        try await access.save(record, expectedVersion: existing?.version)
    }
}
