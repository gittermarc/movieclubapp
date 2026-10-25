import Foundation

/// Immutable copies keep the existing MainActor movie-night domain models unchanged.
nonisolated struct ClubHomeMovieNightInput: Equatable, Sendable, Identifiable {
    let id: UUID
    let groupId: String
    let proposedStart: Date
    let proposerUserId: UUID
    let proposerName: String
    let status: MovieNightEvent.Status
    let suggestedMovie: MovieNightMovieRef?
    let note: String?
    let hasCompletionRecord: Bool
    let planningPayload: MovieNightPlanningPayload?
    let schedulingPayload: MovieNightPlanningPayload?

    /// A value copy for the same central planning rules used by details and
    /// calendar. The synthetic audit dates are never persisted or displayed.
    var planningEvent: MovieNightEvent {
        MovieNightEvent(id: id, groupId: groupId, proposedStart: proposedStart,
            createdAt: proposedStart, updatedAt: proposedStart,
            proposerUserId: proposerUserId, proposerName: proposerName,
            suggestedMovie: suggestedMovie, note: note, status: status,
            planningPayload: planningPayload, schedulingPayload: schedulingPayload)
    }

    var termIdentity: MovieNightTermIdentity? {
        try? MovieNightTermIdentity.resolve(groupID: groupId, eventID: id, start: proposedStart, payload: planningPayload)
    }

    @MainActor init(event: MovieNightEvent) {
        self.init(
            id: event.id, groupId: event.groupId, proposedStart: event.proposedStart,
            proposerUserId: event.proposerUserId, proposerName: event.proposerName,
            status: event.status, suggestedMovie: event.suggestedMovie, note: event.note,
            hasCompletionRecord: event.completionPayload != nil, planningPayload: event.planningPayload,
            schedulingPayload: event.schedulingPayload
        )
    }

    init(
        id: UUID, groupId: String, proposedStart: Date, proposerUserId: UUID,
        proposerName: String, status: MovieNightEvent.Status,
        suggestedMovie: MovieNightMovieRef? = nil, note: String? = nil,
        hasCompletionRecord: Bool = false, planningPayload: MovieNightPlanningPayload? = nil,
        schedulingPayload: MovieNightPlanningPayload? = nil
    ) {
        self.id = id
        self.groupId = groupId
        self.proposedStart = proposedStart
        self.proposerUserId = proposerUserId
        self.proposerName = proposerName
        self.status = status
        self.suggestedMovie = suggestedMovie
        self.note = note
        self.hasCompletionRecord = hasCompletionRecord
        self.planningPayload = planningPayload
        self.schedulingPayload = schedulingPayload
    }
}

nonisolated struct ClubHomeMovieNightResponseInput: Equatable, Sendable {
    let eventId: UUID
    let userId: UUID
    let decision: MovieNightResponse.Decision
    let respondedAt: Date
    let answerContextPayload: MovieNightPlanningPayload?

    @MainActor init(response: MovieNightResponse) {
        self.init(
            eventId: response.eventId, userId: response.userId,
            decision: response.decision, respondedAt: response.respondedAt, answerContextPayload: response.answerContextPayload
        )
    }

    init(eventId: UUID, userId: UUID, decision: MovieNightResponse.Decision, respondedAt: Date,
         answerContextPayload: MovieNightPlanningPayload? = nil) {
        self.eventId = eventId
        self.userId = userId
        self.decision = decision
        self.respondedAt = respondedAt
        self.answerContextPayload = answerContextPayload
    }
}

nonisolated struct ClubHomeSnapshotInput: Sendable {
    let context: ClubHomeContext
    /// The current watched-store projection, including locally accepted rating overlays.
    /// Backlog and draft-file contents deliberately have no input here.
    let movies: [Movie]
    let events: [ClubHomeMovieNightInput]
    let responses: [ClubHomeMovieNightResponseInput]
    let goalsByYear: [Int: Int]
    let areGoalsAvailable: Bool
    let activity: ContentActivityPreviewSnapshot?
    let ratingDisplayMode: RatingDisplayMode
    let sourceState: ClubHomeSourceState
    let now: Date
    let calendar: Calendar
    let timeZone: TimeZone

    init(
        context: ClubHomeContext, movies: [Movie], events: [ClubHomeMovieNightInput],
        responses: [ClubHomeMovieNightResponseInput], goalsByYear: [Int: Int],
        areGoalsAvailable: Bool = true,
        activity: ContentActivityPreviewSnapshot? = nil,
        ratingDisplayMode: RatingDisplayMode = .ratingAverage,
        sourceState: ClubHomeSourceState = .ready,
        now: Date, calendar: Calendar, timeZone: TimeZone
    ) {
        self.context = context
        self.movies = movies
        self.events = events
        self.responses = responses
        self.goalsByYear = goalsByYear
        self.areGoalsAvailable = areGoalsAvailable
        self.activity = activity
        self.ratingDisplayMode = ratingDisplayMode
        self.sourceState = sourceState
        self.now = now
        self.calendar = calendar
        self.timeZone = timeZone
    }
}
