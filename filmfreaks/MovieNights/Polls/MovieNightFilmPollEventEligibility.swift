import Foundation

/// The film question stays attached to its original existing event. Reading
/// eligibility never rewrites either the poll status or participation answers.
nonisolated enum MovieNightFilmPollEventEligibility {
    static func validate(_ poll: MovieNightPoll, event: MovieNightEvent?,
                         actorID: UUID, creating: Bool) throws {
        let content = try poll.filmContent()
        guard let event, event.id == content.eventID, event.id == poll.resultEventID,
              event.groupId == poll.groupId, event.status != .cancelled,
              event.completionPayload == nil, event.planningIssue == nil,
              event.schedulingIssue == nil else { throw MovieNightPollError.conflict }
        guard poll.creatorID == event.proposerUserId else { throw MovieNightPollError.permissionDenied }
        if creating {
            guard actorID == event.proposerUserId else { throw MovieNightPollError.permissionDenied }
            guard event.suggestedMovie == content.originalSuggestedMovie else { throw MovieNightPollError.conflict }
        }
    }
}

nonisolated extension MovieNightPollCommand {
    var targetPoll: MovieNightPoll {
        switch mutation {
        case .create(let poll), .update(let poll, _), .ballot(let poll, _, _): return poll
        }
    }

    var createsPoll: Bool {
        if case .create = mutation { return true }
        return false
    }

    var filmEventID: UUID? {
        try? targetPoll.filmContent().eventID
    }
}
