import Foundation

/// Complete reads reconcile absence; deltas only apply their explicit changes.
/// No device-clock comparison or merging of two own ballot sets is involved.
nonisolated enum MovieNightPollReadMerge {
    static func combined(_ batches: [MovieNightPollCloudBatch]) -> MovieNightPollCloudBatch {
        var result = MovieNightPollCloudBatch()
        for batch in batches {
            if batch.isFullSnapshot {
                result.polls = batch.polls
                result.ballots = batch.ballots
                result.opaqueRecords = batch.opaqueRecords
                result.isFullSnapshot = true
            } else {
                for poll in batch.polls {
                    result.polls.removeAll { $0.id == poll.id && $0.groupId == poll.groupId }
                    result.polls.append(poll)
                }
                for ballot in batch.ballots {
                    result.ballots.removeAll { $0.pollID == ballot.pollID && $0.memberID == ballot.memberID && $0.groupId == ballot.groupId }
                    result.ballots.append(ballot)
                }
                for opaque in batch.opaqueRecords {
                    result.opaqueRecords.removeAll { $0.recordName == opaque.recordName && $0.groupID == opaque.groupID }
                    result.opaqueRecords.append(opaque)
                }
            }
            result.deletedPollIDs += batch.deletedPollIDs
            result.deletedBallotIDs += batch.deletedBallotIDs
            result.deletedOpaqueRecordNames += batch.deletedOpaqueRecordNames
        }
        return result
    }

    static func apply(_ batch: MovieNightPollCloudBatch, groupID: String,
                      to snapshot: inout MovieNightLocalPersistence.Snapshot) throws {
        guard batch.polls.allSatisfy({ $0.groupId == groupID }),
              batch.ballots.allSatisfy({ $0.groupId == groupID }),
              batch.opaqueRecords.allSatisfy({ $0.groupID == groupID }) else {
            throw MovieNightPollError.unreadable
        }
        var polls = snapshot.pollsByGroup[groupID] ?? []
        var ballots = snapshot.pollBallotsByGroup[groupID] ?? []
        if batch.isFullSnapshot {
            let seenPolls = Set(batch.polls.map { MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: $0.id) })
                .union(batch.opaqueRecords.map(\.recordName))
            let seenBallots = Set(batch.ballots.map { MovieNightPollIdentity.ballotRecordName(groupID: groupID,
                pollID: $0.pollID, memberID: $0.memberID) }).union(batch.opaqueRecords.map(\.recordName))
            for poll in polls {
                let name = MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: poll.id)
                let pendingCreation = snapshot.pollRecords.contains {
                    guard $0.groupID == groupID, $0.pollID == poll.id, $0.cloudPending,
                          $0.sourceRemoved != true else { return false }
                    if case .create = $0.command.mutation { return true }
                    return false
                }
                if !seenPolls.contains(name), !pendingCreation { snapshot.pollRemovedKeys.insert(name) }
            }
            for ballot in ballots {
                let name = MovieNightPollIdentity.ballotRecordName(groupID: groupID,
                    pollID: ballot.pollID, memberID: ballot.memberID)
                let pendingCreation = snapshot.pollRecords.contains {
                    guard $0.groupID == groupID, $0.cloudPending, $0.sourceRemoved != true else { return false }
                    if case .ballot(_, nil, let value) = $0.command.mutation {
                        return value.pollID == ballot.pollID && value.memberID == ballot.memberID
                    }
                    return false
                }
                if !seenBallots.contains(name), !pendingCreation { snapshot.pollBallotRemovedKeys.insert(name) }
            }
        }
        for poll in batch.polls {
            let name = MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: poll.id)
            guard !snapshot.pollRemovedKeys.contains(name) else { continue }
            if let index = polls.firstIndex(where: { $0.id == poll.id }) {
                // Cancel is terminal in this schema, even after an older echo.
                if (try? polls[index].status()) == .cancelled, (try? poll.status()) == .open { continue }
                polls[index] = try MovieNightPollFinalizationMerge.preserving(polls[index], in: poll)
            } else { polls.append(poll) }
        }
        for ballot in batch.ballots {
            let name = MovieNightPollIdentity.ballotRecordName(groupID: groupID,
                pollID: ballot.pollID, memberID: ballot.memberID)
            guard !snapshot.pollBallotRemovedKeys.contains(name) else { continue }
            ballots.removeAll { $0.pollID == ballot.pollID && $0.memberID == ballot.memberID }
            ballots.append(ballot)
        }
        for id in batch.deletedPollIDs {
            snapshot.pollRemovedKeys.insert(MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: id))
        }
        for name in batch.deletedBallotIDs {
            guard MovieNightPollIdentity.parseBallotRecordName(name)?.groupID == groupID else {
                throw MovieNightPollError.unreadable
            }
            snapshot.pollBallotRemovedKeys.insert(name)
        }
        for name in batch.deletedOpaqueRecordNames {
            snapshot.pollRemovedKeys.insert(MovieNightPollOpaqueTombstone.key(groupID: groupID, recordName: name))
        }
        polls.removeAll { snapshot.pollRemovedKeys.contains(MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: $0.id)) }
        ballots.removeAll { snapshot.pollBallotRemovedKeys.contains(MovieNightPollIdentity.ballotRecordName(groupID: groupID,
            pollID: $0.pollID, memberID: $0.memberID)) }
        snapshot.pollsByGroup[groupID] = polls
        snapshot.pollBallotsByGroup[groupID] = ballots
        for opaque in batch.opaqueRecords {
            snapshot.pollCloudOpaqueRecords.removeAll { $0.groupID == groupID && $0.recordName == opaque.recordName }
            snapshot.pollCloudOpaqueRecords.append(opaque)
        }
        snapshot.pollCloudOpaqueRecords.removeAll {
            snapshot.pollRemovedKeys.contains($0.recordName) || snapshot.pollBallotRemovedKeys.contains($0.recordName)
                || ($0.groupID == groupID && batch.deletedOpaqueRecordNames.contains($0.recordName))
        }
        for index in snapshot.pollRecords.indices where snapshot.pollRecords[index].groupID == groupID {
            let record = snapshot.pollRecords[index]
            let pollDeleted = snapshot.pollRemovedKeys.contains(MovieNightPollIdentity.pollRecordName(groupID: groupID,
                pollID: record.pollID))
            let ballotDeleted = record.ballot.map { snapshot.pollBallotRemovedKeys.contains(
                MovieNightPollIdentity.ballotRecordName(groupID: groupID, pollID: $0.pollID, memberID: $0.memberID)) } ?? false
            if pollDeleted || ballotDeleted { snapshot.pollRecords[index].sourceRemoved = true }
        }
    }
}
