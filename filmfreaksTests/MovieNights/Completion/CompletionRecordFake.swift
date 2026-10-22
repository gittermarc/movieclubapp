import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class CompletionRecordFake: MovieNightEventRecordAccess {
    var stored: CKRecord?
    var revision = 0
    var beforeSave: (() throws -> Void)?
    private(set) var fetchCount = 0
    private(set) var saveCount = 0

    func fetch(_ id: CKRecord.ID) async throws -> MovieNightCloudEventRecord? {
        fetchCount += 1
        guard let stored else { return nil }
        return .init(record: clone(stored), version: String(revision))
    }

    func save(_ record: CKRecord, expectedVersion: String?) async throws {
        let action = beforeSave
        beforeSave = nil
        try action?()
        let current = stored.map { _ in String(revision) }
        guard expectedVersion == current else { throw MovieNightCompletionError.recordVersionChanged }
        stored = clone(record)
        revision += 1
        saveCount += 1
    }

    func install(_ event: MovieNightEvent) throws {
        let record = CKRecord(recordType: "MovieNightEvent", recordID: CKRecord.ID(recordName: event.id.uuidString))
        record["groupId"] = event.groupId as CKRecordValue
        if let payload = event.completionPayload?.cloudString { record[MovieNightCloudCompletionField.name] = payload as CKRecordValue }
        stored = record
        revision += 1
    }

    private func clone(_ record: CKRecord) -> CKRecord {
        let copy = CKRecord(recordType: record.recordType, recordID: record.recordID)
        for key in record.allKeys() { copy[key] = record[key] }
        copy.parent = record.parent
        return copy
    }
}

@MainActor
final class CompletionAsyncGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private(set) var isWaiting = false

    func wait() async {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            isWaiting = true
        }
    }

    func release() {
        let continuation = self.continuation
        self.continuation = nil
        isWaiting = false
        continuation?.resume()
    }
}
