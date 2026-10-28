import Foundation

/// A delegate-facing boundary installed by the existing process owner. Reading
/// this boundary never constructs a live environment, domain store or file.
@MainActor
final class MovieNightReminderNotificationAdmission {
    static let shared = MovieNightReminderNotificationAdmission()

    var permitsForeground: (@MainActor (MovieNightReminderOpeningContext, String, String) -> Bool)?

    func shouldPresent(requestID: String, userInfo: [AnyHashable: Any], title: String, body: String) -> Bool {
        guard Self.claimsPersonalOrigin(requestID: requestID, userInfo: userInfo) else { return true }
        guard let context = Self.decode(requestID: requestID, userInfo: userInfo) else { return false }
        return permitsForeground?(context, title, body) == true
    }

    static func claimsPersonalOrigin(requestID: String?, userInfo: [AnyHashable: Any]) -> Bool {
        // Reserve the unversioned family too: v2 cannot be interpreted as v1,
        // and it cannot acquire generic group-navigation rights either.
        if requestID?.hasPrefix("de.marcfechner.the-movie-club.personal-night-reminder.") == true {
            return true
        }
        if userInfo.keys.contains(where: { ($0 as? String)?.hasPrefix("tmc.personalNightReminder.") == true }) {
            return true
        }
        guard let kind = userInfo["kind"] as? String else { return false }
        let normalized = kind.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.hasPrefix("personalMovieNightReminder") || normalized.hasPrefix("movieNightReminder")
    }

    static func decode(requestID: String, userInfo: [AnyHashable: Any]) -> MovieNightReminderOpeningContext? {
        // The live encoder uses exactly these three keys. No duplicate generic
        // group/event/reviewer claims can contradict the strict personal origin.
        let allowed: Set<String> = [MovieNightNotificationCodec.payloadKey,
            "tmc.personalNightReminder.message.v1", "tmc.personalNightReminder.fire.v1"]
        guard userInfo.keys.allSatisfy({ key in
            guard let key = key as? String else { return false }
            return allowed.contains(key)
        }), let data = userInfo[MovieNightNotificationCodec.payloadKey] as? Data,
              let payload = try? MovieNightReminderPayload.decode(data) else { return nil }
        // Message, fire date and notification title confer no authority to open.
        return MovieNightReminderOpeningContext(requestID: requestID, payload: payload)
    }
}
