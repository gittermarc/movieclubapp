import CloudKit
import Foundation

/// Only the event has a scheduling field. Unknown strings are copied exactly;
/// non-string quarantined values cannot be silently replaced by a cloud write.
@MainActor
enum MovieNightCloudSchedulingField {
    static let name = "schedulingPayload"

    static func decode(_ record: CKRecord) -> MovieNightPlanningPayload? {
        MovieNightCloudPlanningField.decode(record, key: name)
    }

    static func apply(_ payload: MovieNightPlanningPayload?, to record: CKRecord) throws {
        guard let payload else { return }
        guard let string = payload.cloudString else { throw MovieNightPlanningError.unreadable }
        record[name] = string as CKRecordValue
    }
}
