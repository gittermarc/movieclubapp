import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderStrictDecoderTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    private func request() throws -> MovieNightReminderRequest {
        let event = try Support.established(Support.event())
        let plan = try Support.plan(Support.choice(event), source: Support.source(event))
        return try #require(plan.requests.first)
    }

    private func json(_ value: some Encodable) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    @Test(arguments: ["unknownRoot", "futureRoot", "unknownTerm", "futureTerm"])
    func plainPayloadDecoderCannotBypassStrictFieldAndVersionChecks(kind: String) throws {
        let planned = try request()
        let positive = try JSONDecoder().decode(MovieNightReminderPayload.self,
            from: JSONEncoder().encode(planned.payload))
        #expect(positive == planned.payload)
        var object = try json(planned.payload)
        switch kind {
        case "unknownRoot": object["reviewerID"] = Support.member.uuidString
        case "futureRoot": object["schemaVersion"] = 2
        default:
            var term = try #require(object["term"] as? [String: Any])
            if kind == "futureTerm" { term["schemaVersion"] = 2 }
            else { term["updatedAt"] = 123 }
            object["term"] = term
        }
        let data = try JSONSerialization.data(withJSONObject: object)
        if kind == "futureTerm" {
            #expect(throws: MovieNightPlanningError.unreadable) {
                _ = try JSONDecoder().decode(MovieNightReminderPayload.self, from: data)
            }
        } else {
            #expect(throws: MovieNightReminderValueError.invalid) {
                _ = try JSONDecoder().decode(MovieNightReminderPayload.self, from: data)
            }
        }
    }

    @Test(arguments: ["unknownRoot", "futureRoot", "unknownPayload", "futurePayload", "unknownTerm", "futureTerm"])
    func plainReceiptDecoderChecksItsNestedPayloadAndTerm(kind: String) throws {
        let planned = try request()
        let receipt = MovieNightReminderDeliveryReceipt(requestID: planned.id,
            payload: planned.payload, confirmedAt: Support.now)
        let positive = try JSONDecoder().decode(MovieNightReminderDeliveryReceipt.self,
            from: JSONEncoder().encode(receipt))
        #expect(positive == receipt)
        var object = try json(receipt)
        if kind == "unknownRoot" { object["delivered"] = true }
        else if kind == "futureRoot" { object["schemaVersion"] = 2 }
        else {
            var payload = try #require(object["payload"] as? [String: Any])
            if kind == "unknownPayload" { payload["reviewerID"] = Support.member.uuidString }
            else if kind == "futurePayload" { payload["schemaVersion"] = 2 }
            else {
                var term = try #require(payload["term"] as? [String: Any])
                if kind == "futureTerm" { term["schemaVersion"] = 2 }
                else { term["updatedAt"] = 123 }
                payload["term"] = term
            }
            object["payload"] = payload
        }
        let data = try JSONSerialization.data(withJSONObject: object)
        if kind == "futureTerm" {
            #expect(throws: MovieNightPlanningError.unreadable) {
                _ = try JSONDecoder().decode(MovieNightReminderDeliveryReceipt.self, from: data)
            }
        } else {
            #expect(throws: MovieNightReminderValueError.invalid) {
                _ = try JSONDecoder().decode(MovieNightReminderDeliveryReceipt.self, from: data)
            }
        }
    }
}
