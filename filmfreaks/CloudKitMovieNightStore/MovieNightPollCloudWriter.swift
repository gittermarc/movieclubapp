import CloudKit
import Foundation

/// Each ballot is a separate compare-and-replace record. A stale device may
/// neither union its answers with another device nor replace its withdrawal.
@MainActor
struct MovieNightPollCloudWriter {
    let access: any MovieNightEventRecordAccess

    func save(_ records: [MovieNightPollRecord], zoneID: CKRecordZone.ID?,
              parent: CKRecord.Reference?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        try check(isCurrent)
        guard let first = records.first else { throw MovieNightPollError.unreadable }
        let key = try MovieNightPollQueueKey(record: first)
        for entry in records {
            try entry.validate()
            guard entry.sourceRemoved != true, try MovieNightPollQueueKey(record: entry) == key else {
                throw MovieNightPollError.conflict
            }
        }
        let id = recordID(key.recordID, zoneID: zoneID)
        if first.ballot != nil {
            try await saveBallots(records, recordID: id, zoneID: zoneID, parent: parent, isCurrent: isCurrent)
        } else {
            try await savePolls(records, recordID: id, parent: parent, isCurrent: isCurrent)
        }
    }

    private func savePolls(_ records: [MovieNightPollRecord], recordID: CKRecord.ID,
                           parent: CKRecord.Reference?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        let groupID = records[0].groupID
        let fetched = try await access.fetch(recordID)
        try check(isCurrent)
        var current = try fetched.map { try MovieNightPollRecordCodec.poll($0.record, groupID: groupID) }
        // A successful immutable result claim carries its exact accepted open
        // ancestor. An old source-upload ACK may have been lost before that
        // claim. Confirm only this precise historical endpoint; never replay
        // the open payload over a claimed/resolved poll or accept another edit.
        if let current, let plan = try current.finalizationPlan() {
            guard plan.baseline == records.last?.poll else { throw MovieNightPollError.conflict }
            return
        }
        let original = current
        var startIndex = 0
        for (index, entry) in records.enumerated() where current == entry.poll { startIndex = index + 1 }
        for entry in records.dropFirst(startIndex) {
            let change = try entry.command.apply(currentPoll: current, currentBallot: nil,
                actorID: entry.actorID, now: entry.command.requestedAt)
            guard change.poll == entry.poll, change.ballot == nil else { throw MovieNightPollError.unreadable }
            if let poll = change.poll { current = poll }
        }
        guard let result = current, result == records.last?.poll else { throw MovieNightPollError.conflict }
        if fetched != nil, result == original { return }
        try await validateFilmTarget(result, actorID: records[0].actorID,
            zoneID: recordID.zoneID, isCurrent: isCurrent)
        let record = fetched?.record ?? CKRecord(recordType: "MovieNightPoll", recordID: recordID)
        try MovieNightPollRecordCodec.apply(result, to: record)
        if let parent { record.parent = parent }
        try check(isCurrent)
        try await conditionalSave(record, version: fetched?.version)
        try check(isCurrent)
    }

    private func saveBallots(_ records: [MovieNightPollRecord], recordID: CKRecord.ID,
                             zoneID: CKRecordZone.ID?, parent: CKRecord.Reference?,
                             isCurrent: @escaping @MainActor () -> Bool) async throws {
        let first = records[0]
        let pollID = self.recordID(MovieNightPollIdentity.pollRecordName(groupID: first.groupID,
            pollID: first.pollID), zoneID: zoneID)
        guard let source = try await access.fetch(pollID) else { throw MovieNightPollError.conflict }
        try check(isCurrent)
        let poll = try MovieNightPollRecordCodec.poll(source.record, groupID: first.groupID)
        let fetched = try await access.fetch(recordID)
        try check(isCurrent)
        var current = try fetched.map { try MovieNightPollRecordCodec.ballot($0.record, groupID: first.groupID) }
        let original = current
        // A lost ACK can be confirmed after cancellation without a new write.
        if fetched != nil, current == records.last?.ballot { return }
        guard try poll.status() == .open else { throw MovieNightPollError.conflict }
        var startIndex = 0
        for (index, entry) in records.enumerated() where current == entry.ballot { startIndex = index + 1 }
        for entry in records.dropFirst(startIndex) {
            let change = try entry.command.apply(currentPoll: poll, currentBallot: current,
                actorID: entry.actorID, now: entry.command.requestedAt)
            guard change.ballot == entry.ballot, change.poll == nil else { throw MovieNightPollError.unreadable }
            if let ballot = change.ballot { current = ballot }
        }
        guard let result = current, result == records.last?.ballot else { throw MovieNightPollError.conflict }
        if fetched != nil, result == original { return }
        // Read the immutable source and cancellation again after the ballot await.
        // A later cancellation cannot be undone by this independent ballot save.
        guard let latestSource = try await access.fetch(pollID) else { throw MovieNightPollError.conflict }
        try check(isCurrent)
        let latestPoll = try MovieNightPollRecordCodec.poll(latestSource.record, groupID: first.groupID)
        guard try latestPoll.acceptsBallotBaseline(poll) else { throw MovieNightPollError.conflict }
        try await validateFilmTarget(latestPoll, actorID: first.actorID,
            zoneID: zoneID, isCurrent: isCurrent)
        let record = fetched?.record ?? CKRecord(recordType: "MovieNightPollBallot", recordID: recordID)
        try MovieNightPollRecordCodec.apply(result, to: record)
        if let parent { record.parent = parent }
        try check(isCurrent)
        try await conditionalSave(record, version: fetched?.version)
        try check(isCurrent)
    }

    private func conditionalSave(_ record: CKRecord, version: String?) async throws {
        do { try await access.save(record, expectedVersion: version) }
        catch MovieNightCompletionError.recordVersionChanged { throw MovieNightPollError.conflict }
    }

    /// Existing event identity uses the same route/zone as its poll. This is a
    /// client-side fresh read, not an invented cross-record server transaction.
    /// An exact lost ACK above needs no new event/poll write.
    private func validateFilmTarget(_ poll: MovieNightPoll, actorID: UUID,
                                    zoneID: CKRecordZone.ID?,
                                    isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard try poll.kind() == .film else { return }
        let content = try poll.filmContent()
        let eventID = recordID(content.eventID.uuidString, zoneID: zoneID)
        guard let fetched = try await access.fetch(eventID) else { throw MovieNightPollError.conflict }
        try check(isCurrent)
        let event = try MovieNightPlanningRecordCodec.event(fetched.record, groupID: poll.groupId)
        // Candidate and original-film snapshots were fixed at durable local
        // acceptance. Later film edits are a PR-09 target conflict, not a vote.
        try MovieNightFilmPollEventEligibility.validate(poll, event: event,
            actorID: actorID, creating: false)
    }

    private func recordID(_ name: String, zoneID: CKRecordZone.ID?) -> CKRecord.ID {
        zoneID.map { CKRecord.ID(recordName: name, zoneID: $0) } ?? CKRecord.ID(recordName: name)
    }

    private func check(_ isCurrent: @MainActor () -> Bool) throws {
        guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
    }
}
