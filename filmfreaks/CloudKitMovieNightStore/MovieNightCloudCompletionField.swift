import CloudKit
import Foundation

enum MovieNightCloudCompletionField {
    /// CloudKit MovieNightEvent.completionPayload, optional String, UTF-8 JSON v1.
    static let name = "completionPayload"

    static func decode(_ record: CKRecord) -> MovieNightCompletionPayload? {
        guard let raw = record[name] else { return nil }
        if let string = raw as? String { return .init(cloudString: string) }
        // The declared CloudKit schema only permits String. Preserve common
        // wrongly typed fixtures/legacy values in a locked local representation.
        let value: MovieNightCompletionJSON
        if let data = raw as? Data {
            value = .object(["invalidCloudType": .string("Data"), "base64": .string(data.base64EncodedString())])
        } else if let number = raw as? NSNumber, let decimal = Decimal(string: number.stringValue) {
            value = .number(decimal)
        } else if let date = raw as? Date {
            value = .object(["invalidCloudType": .string("Date"), "unixSeconds": .number(Decimal(date.timeIntervalSince1970))])
        } else {
            value = .object(["invalidCloudType": .string(String(describing: type(of: raw))),
                             "representation": .string(String(describing: raw))])
        }
        return .init(quarantinedJSON: value)
    }

    /// No nil assignment exists: absence preserves the server field. This PR
    /// exposes no explicit removal operation.
    static func apply(_ event: MovieNightEvent, to record: CKRecord) throws {
        let stored = decode(record)
        guard let incoming = event.completionPayload else { return }
        _ = try incoming.value(eventID: event.id, groupID: event.groupId)
        if let stored {
            _ = try stored.value(eventID: event.id, groupID: event.groupId)
            guard stored.isSame(as: incoming, eventID: event.id, groupID: event.groupId) else {
                throw MovieNightCompletionError.conflict
            }
            return
        }
        guard let string = incoming.cloudString else { throw MovieNightCompletionError.invalidPayload }
        record[name] = string as CKRecordValue
    }
}
