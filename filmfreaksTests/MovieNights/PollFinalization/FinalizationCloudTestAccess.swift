import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class FinalizationCloudTestAccess: MovieNightEventRecordAccess {
    enum Failure: Error, Equatable { case lostAcknowledgement, interrupted }
    var records: [CKRecord.ID: CKRecord] = [:]
    var versions: [CKRecord.ID: Int] = [:]
    var beforeSave: (@MainActor (CKRecord) async throws -> Void)?
    var afterFetch: (@MainActor (CKRecord.ID) -> Void)?
    var loseAcknowledgements: Set<Int> = []
    var interruptEventCreates = false
    private(set) var saves = 0

    func fetch(_ id: CKRecord.ID) async throws -> MovieNightCloudEventRecord? {
        let result = records[id].map { MovieNightCloudEventRecord(record: clone($0), version: String(versions[id] ?? 0)) }
        let action = afterFetch
        afterFetch = nil
        action?(id)
        return result
    }

    func save(_ record: CKRecord, expectedVersion: String?) async throws {
        let action = beforeSave
        beforeSave = nil
        try await action?(record)
        if record.recordType == "MovieNightEvent", interruptEventCreates { throw Failure.interrupted }
        let version = records[record.recordID].map { _ in String(versions[record.recordID] ?? 0) }
        guard version == expectedVersion else { throw MovieNightCompletionError.recordVersionChanged }
        records[record.recordID] = clone(record)
        versions[record.recordID, default: 0] += 1
        saves += 1
        if loseAcknowledgements.contains(saves) { throw Failure.lostAcknowledgement }
    }

    func install(_ poll: MovieNightPoll) throws {
        let id = CKRecord.ID(recordName: MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id))
        let record = CKRecord(recordType: "MovieNightPoll", recordID: id)
        try MovieNightPollRecordCodec.apply(poll, to: record)
        records[id] = clone(record)
        versions[id, default: 0] += 1
    }

    func install(_ event: MovieNightEvent) throws {
        let id = CKRecord.ID(recordName: event.id.uuidString)
        let record = CKRecord(recordType: "MovieNightEvent", recordID: id)
        MovieNightEventCloudWriter(access: self).applyOrdinaryFields(event, to: record)
        try MovieNightCloudCompletionField.apply(event, to: record)
        records[id] = clone(record)
        versions[id, default: 0] += 1
    }

    /// Model an already present remote field, including future/corrupt data.
    /// Ordinary fixture writes still use the production validation above.
    func installRawCompletionPayload(_ payload: String, eventID: UUID) throws {
        let id = CKRecord.ID(recordName: eventID.uuidString)
        guard let existing = records[id], existing.recordType == "MovieNightEvent" else {
            throw MovieNightCompletionError.invalidPayload
        }
        let record = clone(existing)
        record[MovieNightCloudCompletionField.name] = payload as CKRecordValue
        records[id] = record
        versions[id, default: 0] += 1
    }

    func eventCount() -> Int { records.values.filter { $0.recordType == "MovieNightEvent" }.count }

    private func clone(_ record: CKRecord) -> CKRecord {
        let copy = CKRecord(recordType: record.recordType, recordID: record.recordID)
        for key in record.allKeys() { copy[key] = record[key] }
        copy.parent = record.parent
        return copy
    }
}
