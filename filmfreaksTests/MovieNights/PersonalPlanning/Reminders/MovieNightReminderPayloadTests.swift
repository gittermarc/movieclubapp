import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderPayloadTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    private func plannedRequest() throws -> (MovieNightReminderChoice, MovieNightReminderRequest) {
        let event = try Support.established(Support.event())
        let plan = try Support.plan(Support.choice(event), source: Support.source(event))
        return (try #require(plan.choices.first), try #require(plan.requests.first))
    }

    private func object(_ payload: MovieNightReminderPayload) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any])
    }

    @Test func payloadAndReceiptRoundTripAndStaySeparateFromASavedChoice() throws {
        let (choice, request) = try plannedRequest()
        let decoded = try MovieNightReminderPayload.decode(JSONEncoder().encode(request.payload))
        #expect(decoded == request.payload)
        #expect(decoded.matches(choice))
        #expect(decoded.recipientID == choice.key.memberID)
        #expect(MovieNightReminderNamespace.owns(request.id))
        #expect(!MovieNightReminderNamespace.owns("other.feature.notification"))
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id,
            payload: request.payload, confirmedAt: Support.now)
        let receiptRoundTrip = try MovieNightReminderDeliveryReceipt.decode(JSONEncoder().encode(receipt))
        #expect(receiptRoundTrip == receipt)
        #expect(receiptRoundTrip.matches(choice))
        // The planner produces request values, not this receipt. Constructing
        // the test value represents a controlled future adapter result only.
        var paused = choice
        paused.evidence = MovieNightReminderEvidence(state: .temporary, term: nil, message: nil)
        #expect(!receipt.matches(paused))
    }

    @Test(arguments: ["group", "event", "recipient", "choice", "generation", "term", "revision"])
    func everyRequiredIdentityMustMatchTheCurrentChoice(field: String) throws {
        let (choice, request) = try plannedRequest()
        var json = try object(request.payload)
        switch field {
        case "group": json["groupID"] = "another-group"
        case "event": json["eventID"] = UUID().uuidString
        case "recipient": json["recipientID"] = UUID().uuidString
        case "choice": json["choiceID"] = UUID().uuidString
        case "generation": json["scheduleGeneration"] = choice.generation + 1
        default:
            var term = try #require(json["term"] as? [String: Any])
            if field == "term" {
                term["startMilliseconds"] = (request.payload.term.startMilliseconds + 1_000)
            } else {
                term["revisionID"] = UUID().uuidString
            }
            json["term"] = term
        }
        let encoded = try JSONSerialization.data(withJSONObject: json)
        // Wrong group/event also fail structural term binding; all other
        // well-formed alterations fail the exact current-choice match.
        if field == "group" || field == "event" {
            #expect(throws: MovieNightPlanningError.unreadable) {
                _ = try MovieNightReminderPayload.decode(encoded)
            }
        } else {
            let changed = try MovieNightReminderPayload.decode(encoded)
            #expect(!changed.matches(choice))
            if field == "recipient" {
                #expect(changed.requestID != request.id)
            } else {
                #expect(changed.requestID == request.id)
            }
        }
    }

    @Test(arguments: ["future", "reviewerID", "nestedUnknown", "missingRecipient", "zeroGeneration"])
    func unknownVersionsFieldsAndMissingRecipientAreRejected(field: String) throws {
        let (_, request) = try plannedRequest()
        var json = try object(request.payload)
        switch field {
        case "future": json["schemaVersion"] = 2
        case "reviewerID": json["reviewerID"] = UUID().uuidString
        case "missingRecipient":
            json.removeValue(forKey: "recipientID")
            json["reviewerID"] = Support.member.uuidString
        case "zeroGeneration": json["scheduleGeneration"] = 0
        default:
            var term = try #require(json["term"] as? [String: Any])
            term["updatedAt"] = 123
            json["term"] = term
        }
        let encoded = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: MovieNightReminderValueError.self) {
            _ = try MovieNightReminderPayload.decode(encoded)
        }
    }

    @Test(arguments: ["future", "request", "payloadFuture", "extra"])
    func deliveryReceiptsAlsoRequireStrictVersionAndRequestBinding(field: String) throws {
        let (_, request) = try plannedRequest()
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id,
            payload: request.payload, confirmedAt: Support.now)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(receipt)) as? [String: Any])
        switch field {
        case "future": json["schemaVersion"] = 2
        case "request": json["requestID"] = "other.feature.notification"
        case "payloadFuture":
            var payload = try #require(json["payload"] as? [String: Any])
            payload["schemaVersion"] = 2
            json["payload"] = payload
        default: json["delivered"] = true
        }
        let encoded = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: MovieNightReminderValueError.self) {
            _ = try MovieNightReminderDeliveryReceipt.decode(encoded)
        }
    }
}
