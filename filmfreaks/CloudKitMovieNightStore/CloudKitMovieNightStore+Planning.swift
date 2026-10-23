import CloudKit
import Foundation

extension CloudKitMovieNightStore {
    func savePlanningChanges(_ records: [MovieNightPlanningRecord], finalEvent: MovieNightEvent,
                             creation: MovieNightEvent?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
        let route = try routedDatabase(forGroupId: finalEvent.groupId)
        let id = route.zoneID.map { CKRecord.ID(recordName: finalEvent.id.uuidString, zoneID: $0) }
            ?? CKRecord.ID(recordName: finalEvent.id.uuidString)
        let parent = route.zoneID.map {
            CKRecord.Reference(recordID: CKRecord.ID(recordName: finalEvent.groupId, zoneID: $0), action: .none)
        }
        try await MovieNightEventCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .savePlanning(records, finalEvent: finalEvent, creation: creation, recordID: id, parent: parent, isCurrent: isCurrent)
    }
}
