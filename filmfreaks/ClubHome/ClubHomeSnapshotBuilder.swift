import Foundation

/// A read-only value projection. No stores, persistence, viewed markers or network clients enter here.
nonisolated enum ClubHomeSnapshotBuilder {
    static func containsActionableEvent(_ eventID: UUID, input: ClubHomeSnapshotInput) -> Bool {
        movieNightFocus(input).containsActionableEvent(eventID)
    }

    static func containsMissingRating(_ movieID: UUID, input: ClubHomeSnapshotInput) -> Bool {
        guard let movie = input.movies.first(where: { $0.id == movieID }) else { return false }
        return isMissingRating(movie, context: input.context)
    }

    private static func isMissingRating(_ movie: Movie, context: ClubHomeContext) -> Bool {
        context.hasPersonalContext && context.personalRatingContext.status(in: movie) == .missing
    }

    static func build(input: ClubHomeSnapshotInput) -> ClubHomeSnapshot {
        var calendar = input.calendar
        calendar.timeZone = input.timeZone
        let focus = movieNightFocus(input)
        let upcoming = focus.upcoming
        let responses = latestResponses(input.responses, events: input.events.filter { $0.groupId == input.context.writeContext.groupId })
        let members = input.context.hasCurrentMembers ? input.context.personalRatingContext.members : []
        let memberIDs = Set(members.map(\.id))
        func nightSnapshot(_ event: ClubHomeMovieNightInput) -> ClubHomeMovieNightSnapshot {
            let eventResponses = (responses[event.id].map { Array($0.values) } ?? []).map { value in
                MovieNightResponse(eventId: value.eventId, userId: value.userId, userName: "",
                    decision: value.decision, respondedAt: value.respondedAt,
                    answerContextPayload: value.answerContextPayload)
            }
            let planningEvent = event.planningEvent
            let counts = MovieNightEffectiveResponses.counts(event: planningEvent,
                responses: eventResponses, members: memberIDs)
            return ClubHomeMovieNightSnapshot(
                event: event, acceptedMemberCount: counts.accepted, currentMemberCount: memberIDs.count,
                ownResponse: ownResponse(input: input, event: event, responses: responses),
                timing: ClubHomeMovieNightTiming(start: event.proposedStart, now: input.now,
                    calendar: calendar, timeZone: input.timeZone),
                effectiveStatus: MovieNightEffectiveResponses.status(event: planningEvent,
                    responses: eventResponses, members: memberIDs),
                declinedMemberCount: counts.declined, openMemberCount: counts.open
            )
        }
        let nights = upcoming.map(nightSnapshot)
        let pendingIDs = pendingResponses(input: input, upcoming: upcoming, responses: responses)
        let missing = input.movies.filter {
            isMissingRating($0, context: input.context)
        }.sorted(by: missingRatingOrder)
        let year = calendar.component(.year, from: input.now)
        let watchedCount = input.movies.filter { movie in
            guard let date = movie.watchedDate else { return false }
            return calendar.component(.year, from: date) == year
        }.count
        let activity = input.activity.map {
            ContentActivityPreviewSnapshot(items: Array($0.items.prefix(3)), allItems: $0.allItems)
        }
        return ClubHomeSnapshot(
            context: input.context, generatedAt: input.now, nextMovieNight: focus.event.map(nightSnapshot),
            pendingResponseEventIDs: pendingIDs,
            pendingResponseNights: nights.filter { $0.ownResponse == .pending || $0.ownResponse == .needsAnswer },
            missingRatingCount: missing.count, missingRatingMovieIDs: missing.map(\.id),
            missingRatingPreview: Array(missing.prefix(3)),
            personalRatingsState: ClubHomePersonalRatingsState.project(input, missingCount: missing.count),
            watchedMovieCount: input.movies.count,
            undatedMovieCount: input.movies.filter { $0.watchedDate == nil }.count,
            sourceState: input.sourceState,
            yearlyGoal: ClubHomeYearlyGoal(
                year: year, watchedCount: watchedCount, target: input.goalsByYear[year] ?? 50,
                isSuggestedDefault: input.goalsByYear[year] == nil, isAvailable: input.areGoalsAvailable
            ),
            activity: activity,
            insight: ClubHomeInsightBuilder.build(
                movies: input.movies, users: members, ratingDisplayMode: input.ratingDisplayMode,
                now: input.now, calendar: calendar, timeZone: input.timeZone
            ),
            nextRefreshAt: focus.nextRefreshAt
        )
    }

    private static func ownResponse(
        input: ClubHomeSnapshotInput, event: ClubHomeMovieNightInput,
        responses: [UUID: [UUID: ClubHomeMovieNightResponseInput]]
    ) -> ClubHomeOwnResponse {
        guard input.context.hasPersonalContext, let userID = input.context.selectedUserID else { return .unavailable }
        let value = effective(event: event, response: responses[event.id]?[userID])
        if value.validity == .needsAnswer { return .needsAnswer }
        switch value.decision {
        case .accepted: return .accepted
        case .declined: return .declined
        case .pending: return .pending
        }
    }

    private static func movieNightFocus(_ input: ClubHomeSnapshotInput) -> ClubHomeMovieNightFocus {
        ClubHomeMovieNightFocus.project(events: input.events, groupID: input.context.writeContext.groupId,
            now: input.now, calendar: input.calendar, timeZone: input.timeZone)
    }

    private static func pendingResponses(
        input: ClubHomeSnapshotInput, upcoming: [ClubHomeMovieNightInput],
        responses: [UUID: [UUID: ClubHomeMovieNightResponseInput]]
    ) -> [UUID] {
        guard input.context.hasPersonalContext, let selectedID = input.context.selectedUserID else { return [] }
        return upcoming.filter { event in
            effective(event: event, response: responses[event.id]?[selectedID]).decision == .pending
        }.map(\.id)
    }

    private static func effective(event: ClubHomeMovieNightInput, response: ClubHomeMovieNightResponseInput?) -> MovieNightEffectiveResponses.Value {
        MovieNightEffectiveResponses.project(term: event.termIdentity, hasResponse: response != nil,
            decision: response?.decision, payload: response?.answerContextPayload,
            userID: response?.userId, respondedAt: response?.respondedAt)
    }

    private static func latestResponses(
        _ values: [ClubHomeMovieNightResponseInput], events: [ClubHomeMovieNightInput]
    ) -> [UUID: [UUID: ClubHomeMovieNightResponseInput]] {
        var result: [UUID: [UUID: ClubHomeMovieNightResponseInput]] = [:]
        for value in values {
            if let previous = result[value.eventId]?[value.userId] {
                if let event = events.first(where: { $0.id == value.eventId }) {
                    guard MovieNightEffectiveResponses.prefers(effective(event: event, response: value), at: value.respondedAt,
                        over: effective(event: event, response: previous), at: previous.respondedAt) else { continue }
                } else {
                    guard MovieNightEffectiveResponses.newer(decision: value.decision, at: value.respondedAt,
                        than: previous.decision, at: previous.respondedAt) else { continue }
                }
            }
            result[value.eventId, default: [:]][value.userId] = value
        }
        return result
    }

    static func missingRatingOrder(_ lhs: Movie, _ rhs: Movie) -> Bool {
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
}
