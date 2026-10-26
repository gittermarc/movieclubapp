import CloudKit
import Foundation

extension MovieNightPollFinalizationCloudWriter {
    /// Recovery checks the server before a missing local target is published.
    /// A remote attempt/deletion must not become a newly fabricated local event.
    func checkTarget(_ original: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
                     zoneID: CKRecordZone.ID?,
                     isCurrent: @escaping @MainActor () -> Bool) async throws {
        let plan = try original.canonicalized()
        try plan.validate()
        if plan.isFilm {
            try await checkFilmTarget(plan, poll: poll, zoneID: zoneID, isCurrent: isCurrent)
            return
        }
        guard try poll.finalizationPlan() == plan else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        try check(isCurrent)
        let sourceID = recordID(MovieNightPollIdentity.pollRecordName(groupID: plan.groupID,
            pollID: plan.pollID), zoneID: zoneID)
        guard let source = try await access.fetch(sourceID) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        let current = try MovieNightPollRecordCodec.poll(source.record, groupID: plan.groupID)
        guard try current.finalizationPlan() == plan else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        let id = recordID(plan.resultEvent.id.uuidString, zoneID: zoneID)
        let target = try await access.fetch(id)
        try check(isCurrent)
        if let target { try requireExactTarget(target, plan: plan) }
        else if try current.status() == .resolved || current.finalizationDeliveryAttemptID() != nil {
            throw MovieNightPollFinalizationCloudError.ambiguousMissingTarget
        }
    }

    /// Invoked by the existing event outbox. Poll and event remain separate
    /// records. The durable server fence distinguishes a fresh creation from an
    /// uncertain replay; an uncertain absent target is never reconstructed.
    func deliver(_ original: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
                 parent: CKRecord.Reference?,
                 isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        let plan = try original.canonicalized()
        try plan.validate()
        if plan.isFilm {
            return try await deliverFilm(plan, zoneID: zoneID, isCurrent: isCurrent)
        }
        try check(isCurrent)
        let pollID = recordID(MovieNightPollIdentity.pollRecordName(groupID: plan.groupID,
            pollID: plan.pollID), zoneID: zoneID)
        let eventID = recordID(plan.resultEvent.id.uuidString, zoneID: zoneID)
        guard var fetched = try await access.fetch(pollID) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        var poll = try MovieNightPollRecordCodec.poll(fetched.record, groupID: plan.groupID)
        guard try poll.finalizationPlan() == plan else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        var target = try await access.fetch(eventID)
        try check(isCurrent)
        if let target {
            try requireExactTarget(target, plan: plan)
        } else {
            guard try poll.status() == .claimed,
                  try poll.finalizationDeliveryAttemptID() == nil else {
                throw MovieNightPollFinalizationCloudError.ambiguousMissingTarget
            }
            // A fresh unique attempt authorizes a missing-target create only
            // inside this invocation. Reading somebody else's fence never does.
            let attemptID = UUID()
            let fenced = try plan.deliveryPoll(attemptID: attemptID)
            try MovieNightPollRecordCodec.apply(fenced, to: fetched.record)
            try check(isCurrent)
            do {
                try await access.save(fetched.record, expectedVersion: fetched.version)
                try check(isCurrent)
            } catch {
                try check(isCurrent)
                guard let actual = try await access.fetch(pollID) else { throw error }
                try check(isCurrent)
                let actualPoll = try MovieNightPollRecordCodec.poll(actual.record, groupID: plan.groupID)
                guard actualPoll == fenced else {
                    throw MovieNightPollFinalizationCloudError.sourceConflict
                }
            }
            // Refetch to obtain the server change tag for the final CAS. A later
            // finalization or unfamiliar modification cannot be overwritten.
            guard let actual = try await access.fetch(pollID) else {
                throw MovieNightPollFinalizationCloudError.sourceConflict
            }
            try check(isCurrent)
            let actualPoll = try MovieNightPollRecordCodec.poll(actual.record, groupID: plan.groupID)
            guard actualPoll == fenced else { throw MovieNightPollFinalizationCloudError.sourceConflict }
            fetched = actual
            poll = actualPoll
            let record = CKRecord(recordType: "MovieNightEvent", recordID: eventID)
            let writer = MovieNightEventCloudWriter(access: access)
            writer.applyOrdinaryFields(plan.resultEvent, to: record)
            try MovieNightCloudCompletionField.apply(plan.resultEvent, to: record)
            try MovieNightCloudSchedulingField.apply(plan.resultEvent.schedulingPayload, to: record)
            if let parent { record.parent = parent }
            try check(isCurrent)
            do {
                try await access.save(record, expectedVersion: nil)
                try check(isCurrent)
            } catch {
                // Includes lost create ACKs and concurrent unexpected targets.
                // No second create is attempted, even if the reread is absent.
                try check(isCurrent)
                guard let actualTarget = try await access.fetch(eventID) else {
                    throw MovieNightPollFinalizationCloudError.ambiguousMissingTarget
                }
                try check(isCurrent)
                try requireExactTarget(actualTarget, plan: plan)
            }
            target = try await access.fetch(eventID)
            try check(isCurrent)
            guard let target else { throw MovieNightPollFinalizationCloudError.ambiguousMissingTarget }
            try requireExactTarget(target, plan: plan)
        }
        if try poll.status() == .resolved { return poll }
        let resolved = try plan.resolvedPoll(deliveryAttemptID: poll.finalizationDeliveryAttemptID())
        try MovieNightPollRecordCodec.apply(resolved, to: fetched.record)
        try check(isCurrent)
        do {
            try await access.save(fetched.record, expectedVersion: fetched.version)
            try check(isCurrent)
            return resolved
        } catch {
            try check(isCurrent)
            guard let actual = try await access.fetch(pollID) else { throw error }
            try check(isCurrent)
            let actualPoll = try MovieNightPollRecordCodec.poll(actual.record, groupID: plan.groupID)
            if actualPoll == resolved { return actualPoll }
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
    }

    private func requireExactTarget(_ target: MovieNightCloudEventRecord,
                                    plan: MovieNightPollFinalizationPlan) throws {
        do {
            let event = try MovieNightPlanningRecordCodec.event(target.record, groupID: plan.groupID)
            guard try matches(event, plan: plan) else { throw MovieNightPollFinalizationCloudError.targetConflict }
        } catch {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
    }
}
