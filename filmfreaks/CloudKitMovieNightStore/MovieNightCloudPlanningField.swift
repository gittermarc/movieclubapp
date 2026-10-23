import CloudKit
import Foundation

@MainActor
enum MovieNightCloudPlanningField {
    static let event = "planningPayload"
    static let response = "answerContextPayload"

    static func decode(_ record: CKRecord, key: String) -> MovieNightPlanningPayload? {
        guard let raw = record[key] else { return nil }
        if let string = raw as? String { return .init(cloudString: string) }
        if let data = raw as? Data {
            return .init(quarantinedJSON: .object(["invalidCloudType": .string("Data"),
                "base64": .string(data.base64EncodedString())]))
        }
        if let number = raw as? NSNumber, let value = Decimal(string: number.stringValue) {
            return .init(quarantinedJSON: .number(value))
        }
        if let date = raw as? Date {
            return .init(quarantinedJSON: .object(["invalidCloudType": .string("Date"),
                "unixSeconds": .number(Decimal(date.timeIntervalSince1970))]))
        }
        return .init(quarantinedJSON: .object(["invalidCloudType": .string(String(describing: type(of: raw))),
            "representation": .string(String(describing: raw))]))
    }
}
