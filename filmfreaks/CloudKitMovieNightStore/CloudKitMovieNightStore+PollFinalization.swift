import CloudKit
import Foundation

extension CloudKitMovieNightStore: MovieNightPollFinalizationCloudWriting {
    func readFinalizationSource(groupID: String, pollID: UUID,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPollFinalizationSource {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: groupID)
        let access = CloudKitMovieNightEventRecordAccess(database: route.db)
        let writer = MovieNightPollFinalizationCloudWriter(access: access)
        let id = writer.recordID(MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: pollID), zoneID: route.zoneID)
        guard let first = try await access.fetch(id) else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        try writer.check(isCurrent)
        let poll = try MovieNightPollRecordCodec.poll(first.record, groupID: groupID)
        try poll.validate()
        let query = CKQuery(recordType: "MovieNightPollBallot", predicate: NSPredicate(format: "%K == %@", groupIdKey, groupID))
        let records = try await queryAllRecords(database: route.db, query: query, zoneID: route.zoneID)
        try writer.check(isCurrent)
        var ballots: [MovieNightPollBallot] = []
        var seen: Set<CKRecord.ID> = []
        for record in records {
            guard seen.insert(record.recordID).inserted else { throw MovieNightPollError.unreadable }
            let ballot = try MovieNightPollRecordCodec.ballot(record, groupID: groupID)
            if ballot.pollID == pollID { ballots.append(ballot) }
        }
        guard let last = try await access.fetch(id) else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        try writer.check(isCurrent)
        guard try MovieNightPollRecordCodec.poll(last.record, groupID: groupID) == poll,
              last.version == first.version else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        return MovieNightPollFinalizationSource(poll: poll, ballots: ballots.sorted {
            if $0.memberID != $1.memberID { return $0.memberID.uuidString < $1.memberID.uuidString }
            return $0.revision.uuidString < $1.revision.uuidString
        })
    }

    func claimFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: plan.groupID)
        return try await MovieNightPollFinalizationCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .claim(plan, zoneID: route.zoneID, parent: finalizationParent(groupID: plan.groupID, zoneID: route.zoneID), isCurrent: isCurrent)
    }

    func deliverFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: plan.groupID)
        return try await MovieNightPollFinalizationCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .deliver(plan, zoneID: route.zoneID, parent: finalizationParent(groupID: plan.groupID, zoneID: route.zoneID), isCurrent: isCurrent)
    }

    func authorizeFilmApplication(_ plan: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: plan.groupID)
        return try await MovieNightPollFinalizationCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .authorizeFilmApplication(plan, application: application, zoneID: route.zoneID,
                parent: finalizationParent(groupID: plan.groupID, zoneID: route.zoneID), isCurrent: isCurrent)
    }

    func readFilmFinalizationTarget(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightEvent {
        guard plan.isFilm else { throw MovieNightPollError.unreadable }
        try plan.validate()
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: plan.groupID)
        let writer = MovieNightPollFinalizationCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
        let target = try await writer.filmTarget(plan, zoneID: route.zoneID, isCurrent: isCurrent)
        return target.event
    }

    func checkFinalizationTarget(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        let route = try routedDatabase(forGroupId: plan.groupID)
        try await MovieNightPollFinalizationCloudWriter(access: CloudKitMovieNightEventRecordAccess(database: route.db))
            .checkTarget(plan, poll: poll, zoneID: route.zoneID, isCurrent: isCurrent)
    }

    private func finalizationParent(groupID: String, zoneID: CKRecordZone.ID?) -> CKRecord.Reference? {
        zoneID.map { CKRecord.Reference(recordID: CKRecord.ID(recordName: groupID, zoneID: $0), action: .none) }
    }
}
