import Foundation
import CloudKit

extension CloudKitGroupStore {
    /// Read-only admission. A cached context supplies routing, never permission or membership.
    /// No public database, invitation acceptance, zone creation, or subscription changes.
    func resolveAccessiblePushGroup(_ groupID: String) async throws -> GroupContext {
        guard DataSafetyRuntime.allowsLiveServices else {
            throw AppPushNavigationError.temporarilyUnavailable
        }
        guard try await fetchAccountStatus() == .available else {
            throw AppPushNavigationError.noPermission
        }
        do {
            let candidate: GroupContext
            if let known = GroupContextStore.context(forGroupId: groupID),
               AppPushNavigationCoordinator.isValid(known) {
                candidate = known
            } else {
                let owned = try await fetchGroupContexts(in: privateDB, scope: .private)
                let shared = try await fetchGroupContexts(in: sharedDB, scope: .shared)
                guard let found = (owned + shared).first(where: { $0.id == groupID }) else {
                    throw AppPushNavigationError.unknownGroup
                }
                candidate = found
            }
            let zone = CKRecordZone.ID(zoneName: candidate.zoneName, ownerName: candidate.ownerName)
            let database = candidate.scope == .shared ? sharedDB : privateDB
            let record = try await database.record(for: CKRecord.ID(recordName: groupID, zoneID: zone))
            guard record.recordType == Self.groupRecordType else { throw AppPushNavigationError.unknownGroup }
            var verified = candidate
            verified.name = (record[Self.nameKey] as? String) ?? candidate.name
            return verified
        } catch let error as AppPushNavigationError {
            throw error
        } catch let error as CKError {
            switch error.code {
            case .permissionFailure, .notAuthenticated: throw AppPushNavigationError.noPermission
            case .unknownItem, .zoneNotFound, .userDeletedZone: throw AppPushNavigationError.unknownGroup
            default: throw AppPushNavigationError.temporarilyUnavailable
            }
        }
    }
}
