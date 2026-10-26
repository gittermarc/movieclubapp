import CloudKit
import Foundation

extension MovieNightPollFinalizationCloudWriter {
    /// The event patch and poll resolution are deliberately separate commits.
    /// Append-only event evidence confirms a lost ACK even after a later edit.
    func deliverFilm(_ plan: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        try check(isCurrent)
        let pollID = recordID(MovieNightPollIdentity.pollRecordName(groupID: plan.groupID,
            pollID: plan.pollID), zoneID: zoneID)
        guard let source = try await access.fetch(pollID) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        let poll = try MovieNightPollRecordCodec.poll(source.record, groupID: plan.groupID)
        guard try poll.finalizationPlan() == plan else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        let applications = try poll.finalizationFilmApplications()
        let target = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
        if try !plan.hasAppliedProof(target.event) {
            guard try poll.status() == .claimed else {
                throw MovieNightPollFinalizationCloudError.targetConflict
            }
            try await requireFilmSource(plan, zoneID: zoneID, isCurrent: isCurrent)
            let patched = try plan.patchedTarget(target.event, application: applications.last)
            // Use the current record and its actual change tag. Untouched note,
            // scheduling, completion and future fields are never replaced.
            let writer = MovieNightEventCloudWriter(access: access)
            writer.applyMovie(patched.suggestedMovie, to: target.record.record)
            target.record.record["updatedAt"] = patched.updatedAt as CKRecordValue
            guard let payload = patched.planningPayload?.cloudString else {
                throw MovieNightPollError.unreadable
            }
            target.record.record[MovieNightCloudPlanningField.event] = payload as CKRecordValue
            try check(isCurrent)
            do {
                try await access.save(target.record.record, expectedVersion: target.record.version)
                try check(isCurrent)
            } catch {
                try check(isCurrent)
                let actual = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
                guard try plan.hasAppliedProof(actual.event) else {
                    throw MovieNightPollFinalizationCloudError.targetConflict
                }
            }
            let actual = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
            guard try plan.hasAppliedProof(actual.event) else {
                throw MovieNightPollFinalizationCloudError.targetConflict
            }
        }
        if try poll.status() == .resolved { return poll }
        let resolved = try plan.resolvedPoll(deliveryAttemptID: poll.finalizationDeliveryAttemptID(),
            filmApplications: applications)
        try MovieNightPollRecordCodec.apply(resolved, to: source.record)
        try check(isCurrent)
        do {
            try await access.save(source.record, expectedVersion: source.version)
            try check(isCurrent)
            return resolved
        } catch {
            try check(isCurrent)
            guard let actual = try await access.fetch(pollID) else { throw error }
            try check(isCurrent)
            let actualPoll = try MovieNightPollRecordCodec.poll(actual.record, groupID: plan.groupID)
            if try actualPoll.finalizationPlan() == plan, try actualPoll.status() == .resolved,
               try actualPoll.finalizationFilmApplications().starts(with: applications) { return actualPoll }
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
    }
}
