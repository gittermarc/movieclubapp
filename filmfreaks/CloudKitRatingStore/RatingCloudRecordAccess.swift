import CloudKit
import Foundation

struct RatingCloudRecordRoute {
    let databaseScope: CKDatabase.Scope
    let zoneID: CKRecordZone.ID?
}

/// Record-level seam: tests exercise the real codec/conflict logic without iCloud.
@MainActor
protocol RatingCloudRecordAccess {
    func route(groupId: String?) throws -> RatingCloudRecordRoute
    func fetch(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws -> CKRecord
    func save(_ record: CKRecord, route: RatingCloudRecordRoute) async throws -> CKRecord
    func delete(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws
}

struct CloudKitRatingRecordAccess: RatingCloudRecordAccess {
    let container: CKContainer
    var contextLookup: (String) -> GroupContext? = { GroupContextStore.context(forGroupId: $0) }

    func route(groupId: String?) throws -> RatingCloudRecordRoute {
        let value = try CloudKitRouting.route(
            container: container, groupId: groupId, contextLookup: contextLookup
        )
        return RatingCloudRecordRoute(databaseScope: value.db.databaseScope, zoneID: value.zoneID)
    }

    func fetch(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws -> CKRecord {
        try await database(route).record(for: id)
    }

    func save(_ record: CKRecord, route: RatingCloudRecordRoute) async throws -> CKRecord {
        do {
            let results = try await database(route).modifyRecords(
                saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            guard let result = results.saveResults[record.recordID] else {
                throw RatingCloudTransportError.missingOperationResult
            }
            return try result.get()
        } catch {
            throw RatingCloudRecordErrors.itemError(error, recordID: record.recordID)
        }
    }

    func delete(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws {
        do {
            let results = try await database(route).modifyRecords(
                saving: [], deleting: [id], savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            guard let result = results.deleteResults[id] else {
                throw RatingCloudTransportError.missingOperationResult
            }
            try result.get()
        } catch {
            throw RatingCloudRecordErrors.itemError(error, recordID: id)
        }
    }

    private func database(_ route: RatingCloudRecordRoute) throws -> CKDatabase {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        switch route.databaseScope {
        case .private: return container.privateCloudDatabase
        case .shared: return container.sharedCloudDatabase
        case .public: return container.publicCloudDatabase
        @unknown default: throw RatingCloudTransportError.invalidRoute
        }
    }
}

enum RatingCloudRecordErrors {
    static func itemError(_ error: any Error, recordID: CKRecord.ID) -> any Error {
        guard let cloudError = error as? CKError,
              cloudError.code == .partialFailure,
              let item = cloudError.partialErrorsByItemID?[recordID]
        else { return error }
        return item
    }

    static func isMissing(_ error: any Error) -> Bool {
        (error as? CKError)?.code == .unknownItem
    }
}
