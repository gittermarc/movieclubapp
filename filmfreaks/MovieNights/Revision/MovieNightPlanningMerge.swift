import Foundation

nonisolated enum MovieNightPlanningMerge {
    /// The fetched server planning version is not ranked by a device clock.
    /// Known predecessor echoes cannot undo an accepted local operation.
    static func preferred(local: MovieNightEvent, remote: MovieNightEvent,
                          records: [MovieNightPlanningRecord]) throws -> MovieNightEvent {
        let result = try planningPreferred(local: local, remote: remote, records: records)
        return try MovieNightFilmSelectionProof.preserving(local,
            in: MovieNightSchedulingMerge.preserving(local, in: result))
    }

    private static func planningPreferred(local: MovieNightEvent, remote: MovieNightEvent,
                                          records: [MovieNightPlanningRecord]) throws -> MovieNightEvent {
        let changes = records.filter { $0.groupID == local.groupId && $0.eventID == local.id && $0.event != nil }
        // Retain a fetched future/corrupt value rather than hiding it underneath
        // a pending local intent. Its receipt remains available for recovery.
        if remote.schedulingIssue != nil { return remote }
        if let last = changes.last, last.cloudPending {
            if remote.completionPayload != nil { return remote }
            if remote.planningPayload != nil, remote.planningIssue != nil { throw MovieNightPlanningError.unreadable }
            return local
        }
        guard local.completionPayload == nil, remote.completionPayload == nil,
              local.planningPayload != nil || remote.planningPayload != nil
                || local.schedulingPayload != nil || remote.schedulingPayload != nil else {
            return local.updatedAt >= remote.updatedAt ? local : remote
        }
        let localIsAccepted = changes.contains { $0.event?.planningPayload == local.planningPayload }
        if localIsAccepted {
            for change in changes {
                guard case .change(let intent) = change.command else { continue }
                if try MovieNightEventChange.matches(remote, intent.baseline) { return local }
            }
        }
        var result = remote
        // A fieldless producer does not remove a known revision. Its actual
        // changed start still participates in answer validity.
        if result.planningPayload == nil { result.planningPayload = local.planningPayload }
        return result
    }
}
