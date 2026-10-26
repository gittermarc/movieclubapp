import Foundation

extension MovieNightStore {
    func adoptPollSnapshot(_ snapshot: MovieNightLocalPersistence.Snapshot) {
        pollsByGroup = snapshot.pollsByGroup
        pollBallotsByGroup = snapshot.pollBallotsByGroup
        pollRecords = snapshot.pollRecords
        pollFinalizations = snapshot.pollFinalizations
        pollBackfillVersions = snapshot.pollBackfillVersions
        pollStoredIssues = snapshot.pollIssues
        pollCloudOpaqueRecords = snapshot.pollCloudOpaqueRecords
        pollRemovedKeys = snapshot.pollRemovedKeys
        pollBallotRemovedKeys = snapshot.pollBallotRemovedKeys
        for issue in snapshot.pollIssues {
            if let group = issue.groupID { pollIssuesByGroup[group] = MovieNightPollError.unreadable.localizedDescription }
        }
        for record in snapshot.pollCloudOpaqueRecords { pollIssuesByGroup[record.groupID] = record.message }
        for (group, polls) in snapshot.pollsByGroup {
            if let problem = polls.compactMap(\.issue).first { pollIssuesByGroup[group] = problem }
        }
    }

    func clearResolvedPollReadIssue(groupID: String) {
        let hasQuarantine = pollStoredIssues.contains { $0.groupID == nil || $0.groupID == groupID }
            || pollCloudOpaqueRecords.contains { $0.groupID == groupID }
            || (pollsByGroup[groupID] ?? []).contains { $0.issue != nil }
        guard !hasQuarantine,
              !pollRecords.contains(where: { $0.groupID == groupID && $0.cloudPending }) else { return }
        pollIssuesByGroup.removeValue(forKey: groupID)
    }

    func restorePollSeeds(_ snapshot: MovieNightLocalPersistence.Snapshot) {
        for record in snapshot.pollRecords {
            if let index = pollRecords.firstIndex(where: { $0.groupID == record.groupID && $0.id == record.id }) {
                // A later receipt's ACK/tombstone must remain monotonic.
                pollRecords[index].cloudPending = pollRecords[index].cloudPending && record.cloudPending
                if record.sourceRemoved == true { pollRecords[index].sourceRemoved = true }
            } else { pollRecords.append(record) }
        }
        if cloudSyncCoordinator?.ensurePollsQueued(pollRecords) == false {
            for record in pollRecords where record.cloudPending {
                pollIssuesByGroup[record.groupID] = "Lokal gespeichert. Die Synchronisierung wird aus dem Annahmebeleg wiederaufgenommen."
            }
        }
    }

    func publishPollReceipt(_ record: MovieNightPollRecord, snapshot: MovieNightLocalPersistence.Snapshot) {
        let group = record.groupID
        if record.poll != nil,
           let actual = snapshot.pollsByGroup[group]?.first(where: { $0.id == record.pollID }) {
            var values = pollsByGroup[group] ?? []
            values.removeAll { $0.id == actual.id }
            values.append(actual)
            pollsByGroup[group] = values
        }
        if let target = record.ballot,
           let actual = snapshot.pollBallotsByGroup[group]?.first(where: {
               $0.pollID == target.pollID && $0.memberID == target.memberID
           }) {
            var values = pollBallotsByGroup[group] ?? []
            values.removeAll { $0.pollID == actual.pollID && $0.memberID == actual.memberID }
            values.append(actual)
            pollBallotsByGroup[group] = values
        }
        pollRemovedKeys.formUnion(snapshot.pollRemovedKeys)
        pollBallotRemovedKeys.formUnion(snapshot.pollBallotRemovedKeys)
    }

    func acknowledgePolls(groupID: String, operationIDs: Set<UUID>) {
        guard !operationIDs.isEmpty else { return }
        let previous = persistenceTask
        persistenceTask = Task { @MainActor in
            await previous?.value
            do {
                try await self.persistence.acknowledgePolls(groupID: groupID, operationIDs: operationIDs)
                for index in self.pollRecords.indices where self.pollRecords[index].groupID == groupID
                    && operationIDs.contains(self.pollRecords[index].id) {
                    self.pollRecords[index].cloudPending = false
                }
            } catch { self.pollIssuesByGroup[groupID] = error.localizedDescription }
        }
    }

    func pollSnapshot() -> MovieNightLocalPersistence.Snapshot {
        MovieNightLocalPersistence.Snapshot(schemaVersion: 5, savedAt: .now,
            eventsByGroup: eventsByGroup, responsesByGroup: responsesByGroup,
            activityByGroup: activityByGroup, presetsByGroup: presetsByGroup,
            planningRecords: planningRecords, pollsByGroup: pollsByGroup,
            pollBallotsByGroup: pollBallotsByGroup, pollRecords: pollRecords,
            pollBackfillVersions: pollBackfillVersions, pollIssues: pollStoredIssues,
            pollCloudOpaqueRecords: pollCloudOpaqueRecords,
            pollRemovedKeys: pollRemovedKeys, pollBallotRemovedKeys: pollBallotRemovedKeys,
            pollFinalizations: pollFinalizations)
    }
}
