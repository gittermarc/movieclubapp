//
//  MovieNightStore+Writes.swift
//  filmfreaks
//
//  Split from MovieNightStore.swift (MOVIENIGHT-STORE-RESPONSIBILITY-SPLIT-1)
//

import Foundation

extension MovieNightStore {

    // MARK: - Write API

    @discardableResult
    func proposeEvent(
        groupId: String,
        proposedStart: Date,
        suggestedMovie: MovieNightMovieRef? = nil,
        note: String? = nil,
        proposerUserId: UUID,
        proposerName: String
    ) -> MovieNightEvent {
        let now = Date()
        var event = MovieNightEvent(
            groupId: groupId,
            proposedStart: proposedStart,
            createdAt: now,
            updatedAt: now,
            proposerUserId: proposerUserId,
            proposerName: proposerName,
            suggestedMovie: suggestedMovie,
            note: note,
            status: .open
        )
        let operationID = UUID()
        if let term = try? MovieNightTermIdentity(groupID: groupId, eventID: event.id,
            revisionID: operationID, start: proposedStart) {
            event.proposedStart = term.date
            event.planningPayload = try? MovieNightPlanningPayload(MovieNightPlanningState(term: term, operationID: operationID))
        } else {
            event.planningPayload = MovieNightPlanningPayload(cloudString: "invalid start")
        }

        var list = eventsByGroup[groupId] ?? []
        list.append(event)
        list.sort(by: { $0.proposedStart < $1.proposedStart })
        eventsByGroup[groupId] = list
        reminderDomainDidChange?(.localEventChanged(groupID: groupId, eventID: event.id))

        let activity = MovieNightActivityEvent(
            groupId: groupId,
            kind: .proposed,
            createdAt: now,
            eventId: event.id,
            eventStart: event.proposedStart,
            actorUserId: proposerUserId,
            actorName: proposerName,
            decision: nil,
            newStatus: .open,
            note: note
        )
        appendActivity(activity, groupId: groupId)

        queueCloudWrites(
            groupId: groupId,
            eventToSave: event,
            responsesToSave: [],
            activityToSave: [activity],
            eventIDsToDelete: [],
            responseDeletes: [],
            activityIDsToDelete: [],
            eventIsCreation: true
        )

        persist()
        return event
    }

    /// Compatibility entry cannot infer what a caller displayed or its admission.
    /// Use apply(_:authority:) with the original baseline and operation ID.
    @discardableResult
    func updateEvent(
        groupId: String, eventId: UUID, proposedStart: Date? = nil,
        note: String?? = nil, status: MovieNightEvent.Status? = nil,
        actorUserId: UUID? = nil, actorName: String? = nil
    ) -> MovieNightPlanningOutcome { .invalidContext }

    func deleteEvent(
        groupId: String,
        eventId: UUID,
        actorUserId: UUID? = nil,
        actorName: String? = nil
    ) {
        let key = MovieNightEventQueueKey(groupId: groupId, eventId: eventId)
        do {
            if try planningIsBlocked?(groupId, eventId) == true { throw MovieNightPlanningError.completionInProgress }
        } catch {
            planningIssuesByEvent[key] = error.localizedDescription
            return
        }
        guard !planningBusy.contains(key), completionPermits.isEmpty,
              !planningRecords.contains(where: { $0.groupID == groupId && $0.eventID == eventId && $0.cloudPending }) else {
            planningIssuesByEvent[key] = MovieNightPlanningError.completionInProgress.localizedDescription
            return
        }
        if eventsByGroup[groupId]?.first(where: { $0.id == eventId })?.completionPayload != nil {
            completionIssuesByEvent[eventId] = MovieNightCompletionError.completionRemovalNotSupported.localizedDescription
            return
        }
        guard activeContext?.groupId == groupId,
              let current = eventsByGroup[groupId]?.first(where: { $0.id == eventId }),
              current.proposerUserId == actorUserId else { return }
        if let issue = current.schedulingIssue {
            planningIssuesByEvent[key] = issue
            return
        }
        let removedResponses = (responsesByGroup[groupId] ?? []).filter { $0.eventId == eventId }
        reminderDomainDidChange?(.eventRemoved(groupID: groupId, eventID: eventId))

        let removed: MovieNightEvent? = {
            guard let list = eventsByGroup[groupId] else { return nil }
            return list.first(where: { $0.id == eventId })
        }()

        if var list = eventsByGroup[groupId] {
            list.removeAll(where: { $0.id == eventId })
            eventsByGroup[groupId] = list
        }

        if var responses = responsesByGroup[groupId] {
            responses.removeAll(where: { $0.eventId == eventId })
            responsesByGroup[groupId] = responses
        }

        var activityToSave: [MovieNightActivityEvent] = []

        if let removed {
            let activity = MovieNightActivityEvent(
                groupId: groupId,
                kind: .deleted,
                createdAt: .now,
                eventId: removed.id,
                eventStart: removed.proposedStart,
                actorUserId: actorUserId ?? removed.proposerUserId,
                actorName: actorName ?? (actorUserId == nil ? "System" : (actorName ?? removed.proposerName)),
                decision: nil,
                newStatus: nil,
                note: removed.note
            )
            appendActivity(activity, groupId: groupId)
            activityToSave.append(activity)
        }

        queueCloudWrites(
            groupId: groupId,
            eventToSave: nil,
            responsesToSave: [],
            activityToSave: activityToSave,
            eventIDsToDelete: [eventId],
            responseDeletes: removedResponses.map { ($0.eventId, $0.userId) },
            activityIDsToDelete: []
        )

        persist()
    }

    /// An eventId-only callback has no displayed term and is deliberately closed.
    /// Existing source compatibility does not create new write rights.
    @discardableResult
    func setResponse(
        groupId: String, eventId: UUID, userId: UUID, userName: String,
        decision: MovieNightResponse.Decision
    ) -> MovieNightPlanningOutcome { .invalidContext }
}
