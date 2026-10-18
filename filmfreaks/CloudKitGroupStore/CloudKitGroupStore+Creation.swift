import Foundation
import CloudKit

extension CloudKitGroupStore {
    func createGroupRecord(name: String, ticket: GroupDiscoveryTicket) async throws -> GroupContext {
        do {
            let account = try await discoveryReader.accountStatus()
            try requireCurrentGroupAccess(ticket)
            try requireAvailableGroupAccount(account)
            let groupID = UUID().uuidString
            let zoneName = "group.\(groupID)"
            let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
            _ = try await createZoneIfNeeded(zoneID: zoneID)
            try requireCurrentGroupAccess(ticket)
            let record = CKRecord(recordType: Self.groupRecordType,
                                  recordID: CKRecord.ID(recordName: groupID, zoneID: zoneID))
            record[Self.nameKey] = name as CKRecordValue
            record[Self.createdAtKey] = Date() as CKRecordValue
            _ = try await privateDB.save(record)
            try requireCurrentGroupAccess(ticket)
            return GroupContext(id: groupID, name: name, scope: .private,
                                zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
        } catch {
            try requireCurrentGroupAccess(ticket)
            throw error
        }
    }
}
