import Foundation

extension MovieNightLocalPersistence {
    /// The actor owns phase progress. Older whole snapshots cannot roll it back
    /// or erase a new event; a later confirmed absence records a permanent fence.
    func preserveFinalizations(stored: Snapshot, incoming: inout Snapshot) throws {
        let received = incoming.pollFinalizations
        for record in received {
            try record.validate()
            if let original = stored.pollFinalizations.first(where: {
                $0.groupID == record.groupID && $0.id == record.id
            }), original.plan != record.plan { throw MovieNightPollError.conflict }
        }
        incoming.pollFinalizations = stored.pollFinalizations
        for index in incoming.pollFinalizations.indices {
            var record = incoming.pollFinalizations[index]
            let known = received.first { $0.groupID == record.groupID && $0.id == record.id }
            if record.phase == .intent {
                record.isRetired = record.isRetired || known?.isRetired == true
            }
            record.targetRemoved = record.targetRemoved || known?.targetRemoved == true
            if record.phase >= .eventCommitted {
                let present = incoming.eventsByGroup[record.groupID]?.contains { $0.id == record.plan.resultEvent.id } == true
                if !present {
                    if let known, known.phase >= .eventCommitted {
                        record.targetRemoved = true
                    } else if !record.targetRemoved,
                              let event = stored.eventsByGroup[record.groupID]?.first(where: { $0.id == record.plan.resultEvent.id }) {
                        incoming.eventsByGroup[record.groupID, default: []].append(event)
                    }
                }
            }
            incoming.pollFinalizations[index] = record
        }
    }
}

/// A claimed choice is immutable across old echoes and later ballot reads.
/// Only its monotonic delivery fence and final resolved marker may advance.
nonisolated enum MovieNightPollFinalizationMerge {
    static func preserving(_ stored: MovieNightPoll, in incoming: MovieNightPoll) throws -> MovieNightPoll {
        guard stored.issue == nil else { return stored }
        guard let plan = try stored.finalizationPlan() else { return incoming }
        guard incoming.issue == nil else { return incoming }
        guard let next = try incoming.finalizationPlan() else { return stored }
        guard next == plan else { throw MovieNightPollError.conflict }
        let storedAttempt = try stored.finalizationDeliveryAttemptID()
        let incomingAttempt = try incoming.finalizationDeliveryAttemptID()
        if let storedAttempt {
            if incomingAttempt == nil { return stored }
            guard incomingAttempt == storedAttempt else { throw MovieNightPollError.conflict }
        }
        if try stored.status() == .resolved, try incoming.status() != .resolved { return stored }
        return incoming
    }
}
