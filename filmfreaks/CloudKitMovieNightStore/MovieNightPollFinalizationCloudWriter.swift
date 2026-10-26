import CloudKit
import Foundation

/// Every authoritative decision compares the actual server poll and its change
/// tag. A successful local task or a reserved event UUID is never a cloud claim.
@MainActor
struct MovieNightPollFinalizationCloudWriter {
    let access: any MovieNightEventRecordAccess
    var now: @MainActor () -> Date = { .now }

    func claim(_ original: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
               parent: CKRecord.Reference?,
               isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        let plan = try original.canonicalized()
        try plan.validate()
        try check(isCurrent)
        let id = recordID(MovieNightPollIdentity.pollRecordName(groupID: plan.groupID,
            pollID: plan.pollID), zoneID: zoneID)
        guard let fetched = try await access.fetch(id) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        let current = try MovieNightPollRecordCodec.poll(fetched.record, groupID: plan.groupID)
        if try current.finalizationPlan() == plan { return current }
        guard current == plan.baseline, try current.status() == .open,
              plan.isFilm || plan.resultEvent.proposedStart > now() else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        if plan.isFilm {
            try await requireFilmDecisionInputs(plan, zoneID: zoneID, isCurrent: isCurrent)
            let target = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
            try plan.validateTargetBaseline(target.event)
        }
        let claimed = try plan.claimedPoll
        try MovieNightPollRecordCodec.apply(claimed, to: fetched.record)
        if let parent { fetched.record.parent = parent }
        try check(isCurrent)
        do {
            try await access.save(fetched.record, expectedVersion: fetched.version)
            try check(isCurrent)
            return claimed
        } catch {
            // The server may have committed despite a lost acknowledgement.
            // Only an exact read of this immutable plan confirms that outcome.
            try check(isCurrent)
            if let reread = try await access.fetch(id) {
                try check(isCurrent)
                let actual = try MovieNightPollRecordCodec.poll(reread.record, groupID: plan.groupID)
                if try actual.finalizationPlan() == plan { return actual }
            }
            if error is MovieNightCompletionError {
                throw MovieNightPollFinalizationCloudError.sourceConflict
            }
            throw error
        }
    }

    func recordID(_ name: String, zoneID: CKRecordZone.ID?) -> CKRecord.ID {
        zoneID.map { CKRecord.ID(recordName: name, zoneID: $0) } ?? CKRecord.ID(recordName: name)
    }

    func check(_ isCurrent: @MainActor () -> Bool) throws {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
    }

    func matches(_ event: MovieNightEvent, plan: MovieNightPollFinalizationPlan) throws -> Bool {
        let expected = plan.resultEvent
        return try MovieNightEventChange.matches(event, expected)
            && MovieNightTermIdentity.milliseconds(event.updatedAt)
                == MovieNightTermIdentity.milliseconds(expected.updatedAt)
    }
}
