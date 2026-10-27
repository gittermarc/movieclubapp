import Foundation
import Testing
import UserNotifications
@testable import filmfreaks

/// Builds value-only UNNotificationRequest objects. No center, delegate,
/// authorization dialog or system setting is touched by these tests.
@MainActor
struct MovieNightNotificationCodecTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    private func request() throws -> MovieNightReminderRequest {
        let event = try Support.established(Support.event())
        let plan = try Support.plan(Support.choice(event), source: Support.source(event))
        return try #require(plan.requests.first)
    }

    @Test func fullPendingProofUsesAbsoluteGregorianUTCAndDoesNotRepeat() throws {
        let desired = try request()
        let system = try MovieNightNotificationCodec.encode(desired, now: Support.now)
        let trigger = try #require(system.trigger as? UNCalendarNotificationTrigger)
        #expect(!trigger.repeats)
        #expect(trigger.dateComponents.timeZone?.secondsFromGMT() == 0)
        #expect(trigger.dateComponents.calendar?.identifier == .gregorian)
        let resolved = try #require(trigger.dateComponents.date)
        let resolvedMilliseconds = try MovieNightTermIdentity.milliseconds(resolved)
        let desiredMilliseconds = try MovieNightTermIdentity.milliseconds(desired.fireDate)
        #expect(resolvedMilliseconds == desiredMilliseconds)
        #expect(MovieNightNotificationCodec.decode(system).request == desired)
        #expect(system.content.title == desired.message.title)
        #expect(system.content.body.contains(desired.payload.recipientID.uuidString))
        #expect(system.content.body.contains(desired.payload.groupID))
    }

    @Test func millisecondInstantSurvivesTheSystemValueRoundTrip() throws {
        let initial = try request()
        let term = try MovieNightTermIdentity(groupID: initial.payload.groupID,
            eventID: initial.payload.eventID, revisionID: UUID(),
            start: Date(timeIntervalSince1970: 2_000_000_000.123))
        let payload = MovieNightReminderPayload(groupID: initial.payload.groupID,
            eventID: initial.payload.eventID, recipientID: initial.payload.recipientID,
            choiceID: initial.payload.choiceID, scheduleGeneration: 99, term: term)
        let desired = MovieNightReminderRequest(payload: payload,
            fireDate: term.date.addingTimeInterval(-1_800), message: initial.message)
        let system = try MovieNightNotificationCodec.encode(desired,
            now: desired.fireDate.addingTimeInterval(-1))
        #expect(MovieNightNotificationCodec.decode(system).request == desired)
    }

    @Test(arguments: ["title", "body", "sound", "repeating", "time", "payload", "futurePayload"])
    func metadataAloneDoesNotProveTheActualPendingRequest(field: String) throws {
        let desired = try request()
        let system = try MovieNightNotificationCodec.encode(desired, now: Support.now)
        let content = try #require(system.content.mutableCopy() as? UNMutableNotificationContent)
        var trigger = system.trigger
        switch field {
        case "title": content.title = "Anderer Titel"
        case "body": content.body = "Anderer Empfänger"
        case "sound": content.sound = nil
        case "repeating":
            let original = try #require(system.trigger as? UNCalendarNotificationTrigger)
            trigger = UNCalendarNotificationTrigger(dateMatching: original.dateComponents, repeats: true)
        case "time":
            let original = try #require(system.trigger as? UNCalendarNotificationTrigger)
            var components = original.dateComponents
            components.minute = (components.minute ?? 0) + 1
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        case "payload": content.userInfo[MovieNightNotificationCodec.payloadKey] = Data("broken".utf8)
        default:
            let data = try JSONEncoder().encode(desired.payload)
            var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
            object["schemaVersion"] = 77
            content.userInfo[MovieNightNotificationCodec.payloadKey] = try JSONSerialization.data(withJSONObject: object)
        }
        let changed = UNNotificationRequest(identifier: system.identifier, content: content, trigger: trigger)
        let actual = MovieNightNotificationCodec.decode(changed)
        #expect(actual.id == system.identifier)
        #expect(actual.request == nil)
    }

    @Test(arguments: ["ff.act.group.activity", "unknown.app.request"])
    func foreignRequestsRetainIdentityWithoutAcquiringAProof(identifier: String) throws {
        let desired = try request()
        let system = try MovieNightNotificationCodec.encode(desired, now: Support.now)
        let foreign = UNNotificationRequest(identifier: identifier,
            content: system.content, trigger: system.trigger)
        let decoded = MovieNightNotificationCodec.decode(foreign)
        #expect(decoded.id == identifier)
        #expect(decoded.request == nil)
    }

    @Test func pastOrExactlyDueRequestsAreNeverConvertedToImmediateNotifications() throws {
        let desired = try request()
        #expect(throws: MovieNightNotificationClientError.invalidRequest) {
            _ = try MovieNightNotificationCodec.encode(desired, now: desired.fireDate)
        }
        #expect(throws: MovieNightNotificationClientError.invalidRequest) {
            _ = try MovieNightNotificationCodec.encode(desired, now: desired.fireDate.addingTimeInterval(1))
        }
    }
}
