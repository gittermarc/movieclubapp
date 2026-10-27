import Foundation
@testable import filmfreaks

/// In-memory values only: no store, defaults, file access or live dependency.
nonisolated struct MovieNightDomainActorFixtures {
    let datePlan: MovieNightPollFinalizationPlan
    let filmPlan: MovieNightPollFinalizationPlan
    let ballot: MovieNightPollBallot
    let application: MovieNightFilmPollApplication
    let record: MovieNightPollFinalizationRecord
    let activity: MovieNightActivityEvent
    let journal: MovieNightCloudDirtyJournalEntry
    let response: MovieNightResponse

    init() throws {
        let now = PollTestSupport.now
        let creator = PollTestSupport.creator
        let members: Set<UUID> = [creator, PollTestSupport.member]
        let datePoll = try PollTestSupport.poll(groupID: FilmPollModelSupport.groupID)
        let dateBallot = try PollTestSupport.ballot(poll: datePoll, memberID: creator)
        let datePlan = try MovieNightPollFinalizationPlan(baseline: datePoll,
            selectedOptionID: datePoll.dateContent().options[0].id, actorID: creator,
            actorName: "Ersteller", memberIDs: members, ballots: [dateBallot], now: now)
        self.datePlan = datePlan
        let event = datePlan.resultEvent
        let movies = [FilmPollModelSupport.movie(title: "Eins"),
            FilmPollModelSupport.movie(title: "Zwei")]
        let filmPoll = try FilmPollModelSupport.poll(movies: movies, event: event,
            source: .init(presetID: UUID(), name: "Gemeinsame Auswahl"))
        let optionID = try filmPoll.filmContent().options[0].id
        let ballot = try FilmPollModelSupport.ballot(poll: filmPoll, favorites: [optionID])
        self.ballot = ballot
        let filmPlan = try MovieNightPollFinalizationPlan(baseline: filmPoll,
            selectedOptionID: optionID, actorID: creator, actorName: "Ersteller",
            memberIDs: members, ballots: [ballot],
            candidates: MovieNightFilmPollCandidates(groupID: event.groupId, backlogMovies: movies),
            event: event, method: .leader, now: now)
        self.filmPlan = filmPlan
        let application = MovieNightFilmPollApplication(eventBaseline: event,
            authorizedAt: now.addingTimeInterval(1), actorID: creator)
        self.application = application
        record = MovieNightPollFinalizationRecord(plan: filmPlan, activationID: UUID(),
            profileActivationID: UUID(), phase: .claimed, poll: try filmPlan.claimedPoll,
            cloudPending: true, pendingFilmApplication: application)
        let edit = MovieNightEventChange(baseline: event, note: .set("Neue Notiz"),
            requestedAt: now)
        let edited = try edit.apply(to: event, actorID: creator)
        activity = MovieNightActivityEvent(id: edit.operationID, groupId: event.groupId,
            kind: .statusChanged, createdAt: now, eventId: event.id,
            eventStart: event.proposedStart, actorUserId: creator, actorName: "Ersteller",
            decision: nil, newStatus: edited.status, note: edited.note,
            editPayload: try MovieNightPlanningPayload(MovieNightEditActivity(change: edit, result: edited)))
        journal = MovieNightCloudDirtyJournalEntry(groupId: event.groupId,
            recordType: .event, recordId: event.id.uuidString, operation: .save,
            token: UUID(), updatedAt: now, event: filmPlan.resultEvent, response: nil,
            responseEventId: nil, responseUserId: nil, activity: nil, preset: nil,
            finalizationPlan: filmPlan)
        let context = try MovieNightAnswerContext(operationID: UUID(), term: event.termIdentity(),
            userID: creator, decision: .accepted, respondedAt: now)
        response = MovieNightResponse(eventId: event.id, userId: creator, userName: "Ersteller",
            decision: .accepted, respondedAt: now,
            answerContextPayload: try MovieNightPlanningPayload(context))
    }
}
