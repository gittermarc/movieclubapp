import Foundation

extension MovieNightLocalPersistence {
    nonisolated struct PollReceipt: Sendable {
        let record: MovieNightPollRecord?
        let snapshot: Snapshot
    }

    /// One synchronous actor turn owns strict disk baseline, acceptance receipt,
    /// atomic replacement and exact read-back. A retry keeps the original ID.
    func commitPoll(_ original: MovieNightPollCommand, actorID: UUID, activationID: UUID,
                    profileActivationID: UUID, cloudPending: Bool,
                    permit: MovieNightCompletionPermit, now: Date? = nil) throws -> PollReceipt {
        try permit.whileValid {
            let command = try decoder.decode(MovieNightPollCommand.self, from: encoder.encode(original))
            var snapshot = try loadConfirmed()
            if let saved = snapshot.pollRecords.first(where: { $0.groupID == command.groupID && $0.id == command.id }) {
                guard saved.command == command, saved.actorID == actorID, saved.sourceRemoved != true else {
                    throw MovieNightPollError.conflict
                }
                return PollReceipt(record: saved, snapshot: snapshot)
            }
            guard !snapshot.pollIssues.contains(where: { $0.blocks(groupID: command.groupID, pollID: command.pollID) }) else {
                throw MovieNightPollError.unreadable
            }
            let pollName = MovieNightPollIdentity.pollRecordName(groupID: command.groupID, pollID: command.pollID)
            guard !snapshot.pollRemovedKeys.contains(pollName),
                  !snapshot.pollCloudOpaqueRecords.contains(where: { $0.groupID == command.groupID && $0.recordName == pollName }) else {
                throw MovieNightPollError.conflict
            }
            let currentPoll = snapshot.pollsByGroup[command.groupID]?.first { $0.id == command.pollID }
            let currentBallot = snapshot.pollBallotsByGroup[command.groupID]?.first {
                $0.pollID == command.pollID && $0.memberID == actorID
            }
            if let eventID = command.filmEventID {
                let matches = (snapshot.eventsByGroup[command.groupID] ?? []).filter { $0.id == eventID }
                guard matches.count == 1,
                      snapshot.pendingCompletionIDs[MovieNightCompletion.storageKey(eventID: eventID,
                        groupID: command.groupID)] == nil else { throw MovieNightPollError.conflict }
                try MovieNightFilmPollEventEligibility.validate(command.targetPoll, event: matches.first,
                    actorID: actorID, creating: command.createsPoll)
            }
            if case .create(let poll) = command.mutation, try poll.kind() == .date {
                guard !(snapshot.pollsByGroup[command.groupID] ?? []).contains(where: { $0.resultEventID == poll.resultEventID }),
                      !(snapshot.eventsByGroup[command.groupID] ?? []).contains(where: { $0.id == poll.resultEventID }) else {
                    throw MovieNightPollError.conflict
                }
            }
            if case .ballot = command.mutation {
                let ballotName = MovieNightPollIdentity.ballotRecordName(groupID: command.groupID, pollID: command.pollID, memberID: actorID)
                guard !snapshot.pollBallotRemovedKeys.contains(ballotName),
                      !snapshot.pollCloudOpaqueRecords.contains(where: { $0.groupID == command.groupID && $0.recordName == ballotName }) else {
                    throw MovieNightPollError.conflict
                }
            }
            let change = try command.apply(currentPoll: currentPoll, currentBallot: currentBallot,
                                           actorID: actorID, now: now ?? .now)
            guard change.poll != nil || change.ballot != nil else { return PollReceipt(record: nil, snapshot: snapshot) }
            if let poll = change.poll {
                var list = snapshot.pollsByGroup[command.groupID] ?? []
                list.removeAll { $0.id == poll.id }; list.append(poll)
                snapshot.pollsByGroup[command.groupID] = list
            }
            if let ballot = change.ballot {
                var list = snapshot.pollBallotsByGroup[command.groupID] ?? []
                list.removeAll { $0.pollID == ballot.pollID && $0.memberID == ballot.memberID }; list.append(ballot)
                snapshot.pollBallotsByGroup[command.groupID] = list
            }
            let record = MovieNightPollRecord(command: command, actorID: actorID,
                activationID: activationID, profileActivationID: profileActivationID,
                poll: change.poll, ballot: change.ballot, cloudPending: cloudPending)
            try record.validate()
            snapshot.pollRecords.append(record)
            try writeVerified(snapshot)
            return PollReceipt(record: record, snapshot: snapshot)
        }
    }

    /// The group is part of an acknowledgement; equal UUIDs elsewhere survive.
    func acknowledgePolls(groupID: String, operationIDs: Set<UUID>) throws {
        var snapshot = try loadConfirmed()
        var changed = false
        for index in snapshot.pollRecords.indices {
            guard snapshot.pollRecords[index].groupID == groupID,
                  operationIDs.contains(snapshot.pollRecords[index].id), snapshot.pollRecords[index].cloudPending else { continue }
            snapshot.pollRecords[index].cloudPending = false
            changed = true
        }
        if changed { try writeVerified(snapshot) }
    }

    /// Only the central, fully read domain transaction may advance a backfill
    /// marker. Ordinary snapshots cannot accidentally certify partial reads.
    func commitPollRead(_ incoming: Snapshot, backfillKey: String?, version: Int = 1,
                        permit: MovieNightCompletionPermit) throws -> Snapshot {
        try permit.whileValid {
            var copy = try mergedSnapshot(incoming)
            if let backfillKey {
                guard version == 1 else { throw MovieNightPollError.unreadable }
                copy.pollBackfillVersions[backfillKey] = max(copy.pollBackfillVersions[backfillKey] ?? 0, version)
            }
            try writeVerified(copy)
            return copy
        }
    }
}
