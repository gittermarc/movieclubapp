import CloudKit
import Foundation

extension MovieNightPollFinalizationCloudWriter {
    /// A fresh explicit authorization retains the original chosen result. It
    /// cannot resurrect an already applied operation or select another target.
    func authorizeFilmApplication(_ original: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication, zoneID: CKRecordZone.ID?,
        parent: CKRecord.Reference?, isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        let plan = try original.canonicalized()
        guard plan.isFilm else { throw MovieNightPollError.invalidInput("Dies ist keine Filmabstimmung.") }
        try plan.validate()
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
        var applications = try poll.finalizationFilmApplications()
        if let existing = applications.first(where: { $0.authorizationID == application.authorizationID }) {
            guard existing == application else {
                throw MovieNightPollFinalizationCloudError.sourceConflict
            }
            // Exact history confirms this authorization's earlier acceptance.
            // Return the current chain without writing or reviving its baseline.
            return poll
        }
        guard try poll.status() == .claimed else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        let target = try await filmTarget(plan, zoneID: zoneID, isCurrent: isCurrent)
        guard try !plan.hasAppliedProof(target.event) else {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
        try plan.validateTargetBaseline(target.event, application: application)
        try await requireFilmSource(plan, zoneID: zoneID, isCurrent: isCurrent)
        applications.append(application)
        let authorized = try plan.applicationPoll(filmApplications: applications,
            deliveryAttemptID: poll.finalizationDeliveryAttemptID())
        try MovieNightPollRecordCodec.apply(authorized, to: source.record)
        if let parent { source.record.parent = parent }
        try check(isCurrent)
        do {
            try await access.save(source.record, expectedVersion: source.version)
            try check(isCurrent)
            return authorized
        } catch {
            try check(isCurrent)
            guard let actual = try await access.fetch(pollID) else { throw error }
            try check(isCurrent)
            let actualPoll = try MovieNightPollRecordCodec.poll(actual.record, groupID: plan.groupID)
            if try actualPoll.finalizationPlan() == plan,
               try actualPoll.finalizationFilmApplications().contains(application) { return actualPoll }
            throw MovieNightPollFinalizationCloudError.sourceConflict
        }
    }
}
