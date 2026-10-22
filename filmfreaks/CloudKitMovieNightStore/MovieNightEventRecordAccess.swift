import CloudKit
import Foundation

struct MovieNightCloudEventRecord {
    let record: CKRecord
    let version: String?
}

/// Local fakes exercise the same fetch/compare/conditional-save path as CloudKit.
@MainActor
protocol MovieNightEventRecordAccess {
    func fetch(_ id: CKRecord.ID) async throws -> MovieNightCloudEventRecord?
    func save(_ record: CKRecord, expectedVersion: String?) async throws
}

struct CloudKitMovieNightEventRecordAccess: MovieNightEventRecordAccess {
    let database: CKDatabase

    func fetch(_ id: CKRecord.ID) async throws -> MovieNightCloudEventRecord? {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        do {
            let record = try await database.record(for: id)
            return .init(record: record, version: record.recordChangeTag)
        } catch let error as CKError where error.code == .unknownItem { return nil }
    }

    func save(_ record: CKRecord, expectedVersion: String?) async throws {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        guard record.recordChangeTag == expectedVersion else { throw MovieNightCompletionError.recordVersionChanged }
        do {
            let result = try await database.modifyRecords(saving: [record], deleting: [],
                savePolicy: .ifServerRecordUnchanged, atomically: true)
            guard let saved = result.saveResults[record.recordID] else {
                throw MovieNightCompletionError.persistenceVerification
            }
            _ = try saved.get()
        } catch {
            let item = RatingCloudRecordErrors.itemError(error, recordID: record.recordID)
            if (item as? CKError)?.code == .serverRecordChanged {
                // Retry must fetch again. It can then confirm the identical fact
                // or report the competing completion; it cannot force overwrite.
                throw MovieNightCompletionError.recordVersionChanged
            }
            throw item
        }
    }
}
