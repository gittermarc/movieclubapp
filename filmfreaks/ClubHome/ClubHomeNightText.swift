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
        // The entire information block is hidden from VoiceOver. Keep this
        // single action in the reading order of ClubHomeNextMovieNightView.
        var parts = [heading, night.clubStatusText]
        if let movie = night.event.suggestedMovie {
            parts += [movie.title, "Euer Filmvorschlag", movie.year]
        } else {
            parts.append("Der Film ist noch offen.")
        }
        parts.append(night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone))
        if let notice = night.timing.notice { parts.append(notice) }
        if let scheduling = night.event.planningEvent.explicitScheduling {
            parts.append("Festgelegt von \(scheduling.memberName)")
        }
        parts += [acceptance, night.clubOwnResponseText]
        let sentences = parts.filter { !$0.isEmpty }.map { part in
            part.hasSuffix(".") || part.hasSuffix("!") || part.hasSuffix("?") ? part : part + "."
        }
        return (sentences + ["Filmabend öffnen"]).joined(separator: " ")
    }
}
