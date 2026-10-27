import Foundation
import UserNotifications

/// The userInfo payload is an exact, independently versioned PR-2 value. The
/// pending proof also checks the actual OS content and absolute UTC trigger.
@MainActor
enum MovieNightNotificationCodec {
    static let payloadKey = "tmc.personalNightReminder.payload.v1"
    private static let messageKey = "tmc.personalNightReminder.message.v1"
    private static let fireKey = "tmc.personalNightReminder.fire.v1"

    static func encode(_ request: MovieNightReminderRequest, now: Date) throws -> UNNotificationRequest {
        try request.payload.validate()
        guard request.fireDate.timeIntervalSinceReferenceDate.isFinite,
              request.fireDate > now else { throw MovieNightNotificationClientError.invalidRequest }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let milliseconds = try MovieNightTermIdentity.milliseconds(request.fireDate)
        var components = calendar.dateComponents([.era, .year, .month, .day, .hour, .minute, .second],
            from: request.fireDate)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.nanosecond = Int((milliseconds % 1_000 + 1_000) % 1_000) * 1_000_000
        guard let resolved = calendar.date(from: components),
              try MovieNightTermIdentity.milliseconds(resolved) == milliseconds else {
            throw MovieNightNotificationClientError.invalidRequest
        }
        let content = UNMutableNotificationContent()
        content.title = request.message.title
        content.body = request.body
        content.sound = .default
        content.userInfo = [payloadKey: try JSONEncoder().encode(request.payload),
            messageKey: try JSONEncoder().encode(request.message),
            fireKey: NSNumber(value: request.fireDate.timeIntervalSinceReferenceDate)]
        return UNNotificationRequest(identifier: request.id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
    }

    static func decode(_ value: UNNotificationRequest) -> MovieNightNotificationPending {
        MovieNightNotificationPending(id: value.identifier, request: decodedRequest(value))
    }

    private static func decodedRequest(_ value: UNNotificationRequest) -> MovieNightReminderRequest? {
        guard MovieNightReminderNamespace.owns(value.identifier),
              let payloadData = value.content.userInfo[payloadKey] as? Data,
              let payload = try? MovieNightReminderPayload.decode(payloadData),
              value.identifier == payload.requestID,
              let messageData = value.content.userInfo[messageKey] as? Data,
              let object = try? JSONSerialization.jsonObject(with: messageData) as? [String: Any],
              Set(object.keys).isSubset(of: ["groupName", "memberName", "movieTitle", "note"]),
              let message = try? JSONDecoder().decode(MovieNightReminderMessage.self, from: messageData),
              let fire = value.content.userInfo[fireKey] as? NSNumber,
              fire.doubleValue.isFinite,
              let trigger = value.trigger as? UNCalendarNotificationTrigger,
              !trigger.repeats,
              trigger.dateComponents.timeZone?.secondsFromGMT() == 0,
              trigger.dateComponents.calendar?.identifier == .gregorian,
              let triggerDate = trigger.dateComponents.date else { return nil }
        let fireDate = Date(timeIntervalSinceReferenceDate: fire.doubleValue)
        guard (try? MovieNightTermIdentity.milliseconds(triggerDate)) ==
                (try? MovieNightTermIdentity.milliseconds(fireDate)),
              value.content.title == message.title else { return nil }
        let request = MovieNightReminderRequest(payload: payload, fireDate: fireDate, message: message)
        guard value.content.body == request.body, value.content.sound != nil else { return nil }
        return request
    }
}
