import Foundation

/// Read-only product rule. Reaching a proposed start never confirms a viewing.
nonisolated struct ClubHomeMovieNightFocus: Sendable {
    let event: ClubHomeMovieNightInput?
    /// Intentionally retains the existing inclusive future rule for response tasks.
    let upcoming: [ClubHomeMovieNightInput]
    let nextRefreshAt: Date

    static func project(
        events: [ClubHomeMovieNightInput], groupID: String?, now: Date,
        calendar: Calendar, timeZone: TimeZone
    ) -> Self {
        var calendar = calendar
        calendar.timeZone = timeZone
        let eligible = events.filter {
            RatingDraftKey.canonicalGroupId($0.groupId) == RatingDraftKey.canonicalGroupId(groupID)
                && !$0.hasCompletionRecord
                && ($0.status == .open || $0.status == .scheduled)
        }
        let upcoming = eligible.filter { $0.proposedStart >= now }.sorted {
            if $0.proposedStart != $1.proposedStart { return $0.proposedStart < $1.proposedStart }
            return $0.id.uuidString < $1.id.uuidString
        }
        let begun = eligible.filter {
            $0.proposedStart <= now && now < windowEnd(start: $0.proposedStart, calendar: calendar)
        }.sorted {
            if $0.proposedStart != $1.proposedStart { return $0.proposedStart > $1.proposedStart }
            return $0.id.uuidString < $1.id.uuidString
        }
        let focus = begun.first ?? upcoming.first
        var boundary = calendar.dateInterval(of: .day, for: now)?.end
            ?? calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            ?? .distantFuture
        // A newer start can replace the current focus before its window ends.
        if let nextStart = upcoming.first(where: { $0.proposedStart > now })?.proposedStart {
            boundary = min(boundary, nextStart)
        }
        if let focus, focus.proposedStart <= now {
            boundary = min(boundary, windowEnd(start: focus.proposedStart, calendar: calendar))
        }
        return Self(event: focus, upcoming: upcoming, nextRefreshAt: boundary)
    }

    /// The upper bound is exclusive. Six hours are elapsed time; days use the
    /// injected local calendar and can be 23 or 25 hours at DST transitions.
    static func windowEnd(start: Date, calendar: Calendar) -> Date {
        let sixHoursLater = start.addingTimeInterval(6 * 3_600)
        return max(calendar.dateInterval(of: .day, for: start)?.end ?? sixHoursLater, sixHoursLater)
    }

    func containsActionableEvent(_ eventID: UUID) -> Bool {
        event?.id == eventID || upcoming.contains { $0.id == eventID }
    }
}
