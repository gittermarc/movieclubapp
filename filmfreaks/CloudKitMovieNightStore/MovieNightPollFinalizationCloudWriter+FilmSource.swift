import CloudKit
import Foundation

extension MovieNightPollFinalizationCloudWriter {
    func requireFilmDecisionInputs(_ plan: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
        isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard let decision = plan.filmDecision else { throw MovieNightPollError.unreadable }
        for row in decision.evaluation.options {
            let id = recordID(row.option.movieRef.movieId.uuidString, zoneID: zoneID)
            let fetched = try await access.fetch(id)
            try check(isCurrent)
            let actual: MovieNightFilmPollCandidateAvailability
            if let fetched {
                let record = fetched.record
                guard record.recordType == "Movie", let payload = record["payload"] as? Data,
                      let isBacklog = record["isBacklog"] as? Bool,
                      let group = record["groupId"] as? String else {
                    throw MovieNightPollError.unreadable
                }
                let movie = try JSONDecoder().decode(Movie.self, from: payload)
                guard movie.id == row.option.movieRef.movieId else { throw MovieNightPollError.unreadable }
                if group != plan.groupID { actual = .outsideGroup }
                else if !isBacklog || movie.watchedDate != nil { actual = .watched }
                else { actual = .available }
            } else { actual = .removed }
            guard actual == row.availability else {
                throw MovieNightPollFinalizationCloudError.sourceConflict
            }
        }
        try await requireFilmSource(plan, zoneID: zoneID, isCurrent: isCurrent)
    }

    /// These are actual reads on the original group route. A cached title or
    /// missing record cannot authorize copying a film into another collection.
    func requireFilmSource(_ plan: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
        isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard let decision = plan.filmDecision else { throw MovieNightPollError.unreadable }
        let id = recordID(decision.selectedMovie.movieId.uuidString, zoneID: zoneID)
        guard let fetched = try await access.fetch(id) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        let record = fetched.record
        guard record.recordType == "Movie", record["groupId"] as? String == plan.groupID,
              let payload = record["payload"] as? Data,
              let isBacklog = record["isBacklog"] as? Bool, isBacklog else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        let movie = try JSONDecoder().decode(Movie.self, from: payload)
        guard movie.id == decision.selectedMovie.movieId, movie.watchedDate == nil else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
    }

    func filmTarget(_ plan: MovieNightPollFinalizationPlan, zoneID: CKRecordZone.ID?,
        isCurrent: @escaping @MainActor () -> Bool) async throws
        -> (record: MovieNightCloudEventRecord, event: MovieNightEvent) {
        let id = recordID(plan.resultEvent.id.uuidString, zoneID: zoneID)
        guard let fetched = try await access.fetch(id) else {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
        try check(isCurrent)
        let event = try MovieNightPlanningRecordCodec.event(fetched.record, groupID: plan.groupID)
        return (fetched, event)
    }

    func checkFilmTarget(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        zoneID: CKRecordZone.ID?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard try poll.finalizationPlan() == plan else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        let pollID = recordID(MovieNightPollIdentity.pollRecordName(groupID: plan.groupID,
            pollID: plan.pollID), zoneID: zoneID)
        guard let fetched = try await access.fetch(pollID) else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        try check(isCurrent)
        let actual = try MovieNightPollRecordCodec.poll(fetched.record, groupID: plan.groupID)
        guard try actual.finalizationPlan() == plan else {
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
        let target = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
        if try plan.hasAppliedProof(target.event) { return }
        guard try actual.status() != .resolved else {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
        try plan.validateTargetBaseline(target.event,
            application: try actual.finalizationFilmApplications().last)
        try await requireFilmSource(plan, zoneID: zoneID, isCurrent: isCurrent)
    }
}
