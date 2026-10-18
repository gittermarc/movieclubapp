import Foundation

/// A read-only value projection. No stores, persistence, viewed markers or network clients enter here.
nonisolated enum ClubHomeSnapshotBuilder {
    static func build(input: ClubHomeSnapshotInput) -> ClubHomeSnapshot {
        var calendar = input.calendar
        calendar.timeZone = input.timeZone
        let upcoming = upcomingEvents(input)
        let responses = latestResponses(input.responses)
        let members = input.context.hasCurrentMembers ? input.context.personalRatingContext.members : []
        let memberIDs = Set(members.map(\.id))
        let nextNight = upcoming.first.map { event in
            let accepted = responses[event.id]?.values.filter {
                $0.decision == .accepted && memberIDs.contains($0.userId)
            }.count ?? 0
            return ClubHomeMovieNightSnapshot(
                event: event, acceptedMemberCount: accepted, currentMemberCount: memberIDs.count
            )
        }
        let pendingIDs = pendingResponses(input: input, upcoming: upcoming, responses: responses)
        let missing = input.context.hasPersonalContext ? input.movies.filter {
            input.context.personalRatingContext.status(in: $0) == .missing
        }.sorted(by: missingRatingOrder) : []
        let year = calendar.component(.year, from: input.now)
        let watchedCount = input.movies.filter { movie in
            guard let date = movie.watchedDate else { return false }
            return calendar.component(.year, from: date) == year
        }.count
        let activity = input.activity.map {
            ContentActivityPreviewSnapshot(items: Array($0.items.prefix(3)), allItems: $0.allItems)
        }
        return ClubHomeSnapshot(
            context: input.context, generatedAt: input.now, nextMovieNight: nextNight,
            pendingResponseEventIDs: pendingIDs, missingRatingCount: missing.count,
            missingRatingPreview: Array(missing.prefix(3)),
            yearlyGoal: ClubHomeYearlyGoal(
                year: year, watchedCount: watchedCount, target: input.goalsByYear[year] ?? 50,
                isSuggestedDefault: input.goalsByYear[year] == nil
            ),
            activity: activity,
            insight: ClubHomeInsightBuilder.build(
                movies: input.movies, users: members, ratingDisplayMode: input.ratingDisplayMode,
                now: input.now, calendar: calendar, timeZone: input.timeZone
            ),
            nextRefreshAt: nextRefreshAt(now: input.now, calendar: calendar, upcoming: upcoming)
        )
    }

    private static func upcomingEvents(_ input: ClubHomeSnapshotInput) -> [ClubHomeMovieNightInput] {
        input.events.filter {
            RatingDraftKey.canonicalGroupId($0.groupId)
                == RatingDraftKey.canonicalGroupId(input.context.writeContext.groupId)
                && $0.status != .cancelled && $0.proposedStart >= input.now
        }.sorted {
            if $0.proposedStart != $1.proposedStart { return $0.proposedStart < $1.proposedStart }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    private static func pendingResponses(
        input: ClubHomeSnapshotInput, upcoming: [ClubHomeMovieNightInput],
        responses: [UUID: [UUID: ClubHomeMovieNightResponseInput]]
    ) -> [UUID] {
        guard input.context.hasPersonalContext, let selectedID = input.context.selectedUserID else { return [] }
        return upcoming.filter { event in
            guard let response = responses[event.id]?[selectedID] else { return true }
            return response.decision == .pending
        }.map(\.id)
    }

    private static func latestResponses(
        _ values: [ClubHomeMovieNightResponseInput]
    ) -> [UUID: [UUID: ClubHomeMovieNightResponseInput]] {
        var result: [UUID: [UUID: ClubHomeMovieNightResponseInput]] = [:]
        for value in values {
            if let previous = result[value.eventId]?[value.userId] {
                guard value.respondedAt > previous.respondedAt
                    || (value.respondedAt == previous.respondedAt
                        && value.decision.rawValue < previous.decision.rawValue) else { continue }
            }
            result[value.eventId, default: [:]][value.userId] = value
        }
        return result
    }

    private static func missingRatingOrder(_ lhs: Movie, _ rhs: Movie) -> Bool {
        if lhs.watchedDate != rhs.watchedDate {
            switch (lhs.watchedDate, rhs.watchedDate) {
            case (.some(let left), .some(let right)): return left > right
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): break
            }
        }
        let titleOrder = lhs.title.compare(
            rhs.title, options: [.caseInsensitive, .diacriticInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        if titleOrder != .orderedSame { return titleOrder == .orderedAscending }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func nextRefreshAt(
        now: Date, calendar: Calendar, upcoming: [ClubHomeMovieNightInput]
    ) -> Date {
        let nextDay = calendar.dateInterval(of: .day, for: now)?.end
            ?? calendar.date(byAdding: .day, value: 1, to: now)
            ?? now.addingTimeInterval(86_400)
        // At the exact proposedStart the event still qualifies (>= now).
        // The tiny one-shot offset expires it only after crossing that boundary.
        guard let event = upcoming.first else { return nextDay }
        return min(nextDay, event.proposedStart.addingTimeInterval(0.001))
    }
}
