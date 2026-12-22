import Foundation

/// Visible and spoken labels use the same snapshot and the same local calendar.
struct ClubHomeNightText {
    let night: ClubHomeMovieNightSnapshot
    let context: ClubHomeContext
    let calendar: Calendar
    let locale: Locale
    let timeZone: TimeZone

    var heading: String {
        night.timing.heading(start: night.event.proposedStart,
            calendar: calendar, locale: locale, timeZone: timeZone)
    }

    var acceptance: String {
        if context.hasCurrentMembers, night.currentMemberCount > 0 {
            return night.clubAcceptanceText
        }
        return "Zusagen werden mit den aktuellen Mitgliedern angezeigt."
    }

    var responseSymbol: String {
        switch night.ownResponse {
        case .accepted: return "checkmark.circle"
        case .declined: return "xmark.circle"
        case .pending: return "clock"
        case .needsAnswer: return "arrow.clockwise.circle"
        case .unavailable: return "person.crop.circle"
        }
    }

    var actionLabel: String {
        let parts = [heading, night.clubStatusText, night.event.suggestedMovie?.title ?? "Der Film ist noch offen.",
         night.event.suggestedMovie?.year ?? "",
         night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone),
         night.timing.notice ?? "", acceptance,
         night.event.planningEvent.explicitScheduling.map { "Festgelegt von \($0.memberName)" } ?? "",
         night.clubOwnResponseText]
        let sentences = parts.filter { !$0.isEmpty }.map { part in
            part.hasSuffix(".") || part.hasSuffix("!") || part.hasSuffix("?") ? part : part + "."
        }
        return (sentences + ["Filmabend öffnen"]).joined(separator: " ")
    }
}
