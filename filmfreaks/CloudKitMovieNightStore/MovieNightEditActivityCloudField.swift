import CloudKit
import Foundation

@MainActor
enum MovieNightEditActivityCloudField {
    static func write(_ payload: MovieNightPlanningPayload?, to record: CKRecord) throws {
        guard let payload else { return }
        guard let string = payload.cloudString else { throw MovieNightPlanningError.unreadable }
        record[MovieNightEditActivity.cloudKey] = string as CKRecordValue
    }

    static func read(_ record: CKRecord) -> MovieNightPlanningPayload? {
        MovieNightCloudPlanningField.decode(record, key: MovieNightEditActivity.cloudKey)
    }
}
