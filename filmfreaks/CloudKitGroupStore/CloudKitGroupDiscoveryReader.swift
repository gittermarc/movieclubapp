import Foundation
import CloudKit

@MainActor
final class CloudKitGroupDiscoveryReader: GroupDiscoveryReading {
    private let container: @MainActor () -> CKContainer

    init(container: @escaping @MainActor () -> CKContainer) {
        self.container = container
    }

    func accountStatus() async throws -> GroupDiscoveryAccount {
        try requireLiveServices()
        let status: CKAccountStatus = try await withCheckedThrowingContinuation { continuation in
            container().accountStatus { status, error in
                if let error { continuation.resume(throwing: error) }
                else { continuation.resume(returning: status) }
            }
        }
        switch status {
        case .available: return .available
        case .noAccount: return .noAccount
        case .restricted: return .restricted
        case .temporarilyUnavailable: return .temporarilyUnavailable
        case .couldNotDetermine: return .couldNotDetermine
        @unknown default: return .couldNotDetermine
        }
    }

    func zones(in scope: GroupScope) async throws -> [GroupDiscoveryZone] {
        try requireLiveServices()
        let database = database(for: scope)
        let zones: [CKRecordZone] = try await withCheckedThrowingContinuation { continuation in
            database.fetchAllRecordZones { zones, error in
                if let error { continuation.resume(throwing: error) }
                else if let zones { continuation.resume(returning: zones) }
                else {
                    continuation.resume(throwing: GroupDiscoveryFailure(kind: .other,
                        message: "CloudKit hat keinen eindeutigen Gruppenbestand zurückgegeben."))
                }
            }
        }
        return zones.map { GroupDiscoveryZone(zoneName: $0.zoneID.zoneName, ownerName: $0.zoneID.ownerName) }
    }

    func root(in zone: GroupDiscoveryZone, scope: GroupScope) async throws -> GroupContext {
        try requireLiveServices()
        guard let groupID = GroupDiscoveryValidation.groupID(in: zone) else {
            throw GroupDiscoveryFailure(kind: .other, message: "Die gespeicherte Gruppenadresse ist ungültig.")
        }
        let zoneID = CKRecordZone.ID(zoneName: zone.zoneName, ownerName: zone.ownerName)
        let record = try await database(for: scope).record(for: CKRecord.ID(recordName: groupID, zoneID: zoneID))
        guard record.recordType == CloudKitGroupStore.groupRecordType else {
            throw GroupDiscoveryFailure(kind: .missing, message: "Die Gruppe ist nicht mehr vorhanden.")
        }
        return GroupContext(id: groupID, name: (record[CloudKitGroupStore.nameKey] as? String) ?? "Filmgruppe",
                            scope: scope, zoneName: zone.zoneName, ownerName: record.recordID.zoneID.ownerName)
    }

    private func database(for scope: GroupScope) -> CKDatabase {
        scope == .private ? container().privateCloudDatabase : container().sharedCloudDatabase
    }

    private func requireLiveServices() throws {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
    }
}
