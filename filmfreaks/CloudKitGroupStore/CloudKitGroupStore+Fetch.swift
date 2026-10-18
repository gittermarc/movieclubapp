//
//  CloudKitGroupStore+Fetch.swift
//  filmfreaks
//

import Foundation
import CloudKit

extension CloudKitGroupStore {

    func createZoneIfNeeded(zoneID: CKRecordZone.ID) async throws -> CKRecordZone {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        // Saving the same zone ID is idempotent. A failed save is not a created zone.
        return try await privateDB.save(CKRecordZone(zoneID: zoneID))
    }

    func deleteRecordZone(in db: CKDatabase, zoneID: CKRecordZone.ID) async throws {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            db.delete(withRecordZoneID: zoneID) { _, error in
                if let error {
                    cont.resume(throwing: error)
                } else {
                    cont.resume(returning: ())
                }
            }
        }
    }

    func parseGroupId(fromZoneName zoneName: String) -> String? {
        let prefix = "group."
        guard zoneName.hasPrefix(prefix) else { return nil }
        let id = String(zoneName.dropFirst(prefix.count))
        return id.isEmpty ? nil : id
    }
}

