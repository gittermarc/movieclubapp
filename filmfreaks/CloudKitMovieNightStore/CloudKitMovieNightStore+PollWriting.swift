import CloudKit
import Foundation

extension CloudKitMovieNightStore {
    func savePollChanges(_ records: [MovieNightPollRecord],
                         isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard isCurrent(), !Task.isCancelled, let first = records.first else {
            throw MovieNightPollError.invalidContext
        }
        let route = try routedDatabase(forGroupId: first.groupID)
        let parent = route.zoneID.map {
            CKRecord.Reference(recordID: CKRecord.ID(recordName: first.groupID, zoneID: $0), action: .none)
        }
        try await MovieNightPollCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .save(records, zoneID: route.zoneID, parent: parent, isCurrent: isCurrent)
    }
}
