import Foundation

extension MovieNightLocalPersistence {
    /// A delayed ordinary snapshot cannot erase a local receipt, withdrawal,
    /// cancellation, quarantined envelope, confirmed tombstone or backfill fact.
    func preservePolls(stored: Snapshot, incoming: inout Snapshot) throws {
        let known = Set(incoming.pollRecords.map { MovieNightPollReceiptIdentity(groupID: $0.groupID, operationID: $0.id) })
        for record in stored.pollRecords {
            if let other = incoming.pollRecords.first(where: { $0.groupID == record.groupID && $0.id == record.id }),
               other.command != record.command { throw MovieNightPollError.conflict }
        }
        let removed = Set(incoming.pollRecords.filter { $0.sourceRemoved == true }.map {
            MovieNightPollReceiptIdentity(groupID: $0.groupID, operationID: $0.id)
        })
        incoming.pollRemovedKeys.formUnion(stored.pollRemovedKeys)
        incoming.pollBallotRemovedKeys.formUnion(stored.pollBallotRemovedKeys)
        incoming.pollRecords = stored.pollRecords.map { record in
            var copy = record
            let key = MovieNightPollReceiptIdentity(groupID: record.groupID, operationID: record.id)
            let pollName = MovieNightPollIdentity.pollRecordName(groupID: record.groupID, pollID: record.pollID)
            if removed.contains(key) || incoming.pollRemovedKeys.contains(pollName) { copy.sourceRemoved = true }
            if let ballot = record.ballot {
                let ballotName = MovieNightPollIdentity.ballotRecordName(groupID: record.groupID, pollID: record.pollID, memberID: ballot.memberID)
                if incoming.pollBallotRemovedKeys.contains(ballotName) { copy.sourceRemoved = true }
            }
            return copy
        }
        for (group, polls) in stored.pollsByGroup {
            for poll in polls {
                let unseen = stored.pollRecords.contains {
                    $0.groupID == group && $0.pollID == poll.id && $0.poll != nil &&
                    (!known.contains(.init(groupID: group, operationID: $0.id)) || $0.cloudPending)
                }
                var list = incoming.pollsByGroup[group] ?? []
                if let index = list.firstIndex(where: { $0.id == poll.id }) {
                    // A real conditional server claim beats locally pending
                    // original creates, information changes or cancellation.
                    // Their receipts remain audit/retry conflicts, never a way
                    // to reopen or replace the immutable accepted choice.
                    if (try? list[index].finalizationPlan()) != nil,
                       (try? poll.finalizationPlan()) == nil {
                        if poll.issue != nil {
                            let raw = try decoder.decode(MovieNightCompletionJSON.self, from: encoder.encode(poll))
                            let issue = MovieNightPollStoredIssue(kind: .poll, groupID: group, raw: raw)
                            if !incoming.pollIssues.contains(issue) { incoming.pollIssues.append(issue) }
                        }
                        incoming.pollsByGroup[group] = list
                        continue
                    }
                    if (try? poll.finalizationPlan()) != nil {
                        list[index] = try MovieNightPollFinalizationMerge.preserving(poll, in: list[index])
                        incoming.pollsByGroup[group] = list
                        continue
                    }
                    let wasCancelled = (try? poll.status()) == .cancelled
                    let incomingCancelled = (try? list[index].status()) == .cancelled
                    if incomingCancelled, poll.issue != nil {
                        let raw = try decoder.decode(MovieNightCompletionJSON.self, from: encoder.encode(poll))
                        let issue = MovieNightPollStoredIssue(kind: .poll, groupID: group, raw: raw)
                        if !incoming.pollIssues.contains(issue) { incoming.pollIssues.append(issue) }
                    }
                    if !incomingCancelled && list[index].issue == nil && (unseen || poll.issue != nil || wasCancelled) {
                        list[index] = poll
                    }
                } else if unseen || poll.issue != nil || (try? poll.status()) == .cancelled ||
                    (try? poll.finalizationPlan()) != nil { list.append(poll) }
                incoming.pollsByGroup[group] = list
            }
        }
        for (group, ballots) in stored.pollBallotsByGroup {
            for ballot in ballots {
                let unseen = stored.pollRecords.contains {
                    $0.groupID == group && $0.pollID == ballot.pollID && $0.ballot?.memberID == ballot.memberID &&
                    (!known.contains(.init(groupID: group, operationID: $0.id)) || $0.cloudPending)
                }
                let target = stored.pollsByGroup[group]?.first { $0.id == ballot.pollID }
                let opaque = target.map { (try? ballot.dateContent(for: $0)) == nil } ?? true
                if unseen || opaque {
                    var list = incoming.pollBallotsByGroup[group] ?? []
                    if let index = list.firstIndex(where: { $0.pollID == ballot.pollID && $0.memberID == ballot.memberID }),
                       let target, (try? list[index].dateContent(for: target)) == nil { continue }
                    list.removeAll { $0.pollID == ballot.pollID && $0.memberID == ballot.memberID }
                    list.append(ballot)
                    incoming.pollBallotsByGroup[group] = list
                }
            }
        }
        for (group, polls) in incoming.pollsByGroup {
            incoming.pollsByGroup[group] = polls.filter {
                !incoming.pollRemovedKeys.contains(MovieNightPollIdentity.pollRecordName(groupID: group, pollID: $0.id))
            }
        }
        for (group, ballots) in incoming.pollBallotsByGroup {
            incoming.pollBallotsByGroup[group] = ballots.filter {
                !incoming.pollBallotRemovedKeys.contains(MovieNightPollIdentity.ballotRecordName(groupID: group, pollID: $0.pollID, memberID: $0.memberID))
            }
        }
        for issue in stored.pollIssues where !incoming.pollIssues.contains(issue) { incoming.pollIssues.append(issue) }
        for opaque in stored.pollCloudOpaqueRecords {
            let deleted = incoming.pollRemovedKeys.contains(opaque.recordName) || incoming.pollBallotRemovedKeys.contains(opaque.recordName) ||
                incoming.pollRemovedKeys.contains(MovieNightPollOpaqueTombstone.key(groupID: opaque.groupID, recordName: opaque.recordName))
            if !deleted, !incoming.pollCloudOpaqueRecords.contains(where: {
                $0.groupID == opaque.groupID && $0.recordName == opaque.recordName && $0.recordType == opaque.recordType
            }) { incoming.pollCloudOpaqueRecords.append(opaque) }
        }
        let removedPolls = incoming.pollRemovedKeys
        let removedBallots = incoming.pollBallotRemovedKeys
        incoming.pollCloudOpaqueRecords.removeAll { opaque in
            removedPolls.contains(opaque.recordName) || removedBallots.contains(opaque.recordName) ||
                removedPolls.contains(MovieNightPollOpaqueTombstone.key(groupID: opaque.groupID, recordName: opaque.recordName))
        }
        incoming.pollBackfillVersions = stored.pollBackfillVersions
    }
}

nonisolated struct MovieNightPollReceiptIdentity: Hashable, Sendable {
    let groupID: String
    let operationID: UUID
}
