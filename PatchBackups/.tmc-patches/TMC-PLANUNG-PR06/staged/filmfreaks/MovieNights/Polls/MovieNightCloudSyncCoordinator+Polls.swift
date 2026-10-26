import Foundation

struct MovieNightPendingPollSave {
    let groupID: String
    let records: [MovieNightPollRecord]
    let token: UUID
}

nonisolated struct MovieNightPollOperationKey: Hashable, Sendable {
    let groupID: String
    let operationID: UUID
    init(groupID: String, operationID: UUID) {
        self.groupID = groupID; self.operationID = operationID
    }
    init(_ record: MovieNightPollRecord) {
        groupID = record.groupID
        operationID = record.id
    }
}

extension MovieNightCloudSyncCoordinator {
    /// Repairs only the existing dirty journal from confirmed snapshot receipts.
    /// The supplied order is the durable acceptance order, never device time.
    @discardableResult
    func ensurePollsQueued(_ records: [MovieNightPollRecord]) -> Bool {
        blockedPollOperations.formUnion(records.filter { $0.sourceRemoved == true }.map(MovieNightPollOperationKey.init))
        var groups: [MovieNightPollQueueKey: [MovieNightPollRecord]] = [:]
        var accepted = true
        for record in records where record.cloudPending {
            do {
                let key = try MovieNightPollQueueKey(record: record)
                groups[key, default: []].append(record)
            } catch {
                accepted = false
                batchDidFail(error, record.groupID)
            }
        }
        for (key, chain) in groups {
            do {
                if let current = pendingPollSaves[key], chain.allSatisfy({ incoming in
                    current.records.contains { $0.id == incoming.id && $0.command == incoming.command && $0.sourceRemoved == incoming.sourceRemoved }
                }) { continue }
                let entry = try dirtyJournal.recordPolls(chain, token: UUID())
                pendingPollSaves[key] = MovieNightPendingPollSave(groupID: key.groupID,
                    records: entry.pollRecords ?? [], token: entry.token)
                publishPendingCount(for: key.groupID)
            } catch {
                accepted = false
                batchDidFail(error, key.groupID)
            }
        }
        scheduleFlush()
        return accepted
    }

    func hasEligiblePolls(groupID: String) -> Bool {
        pendingPollSaves.values.contains { pending in
            pending.groupID == groupID && pending.records.allSatisfy {
                !blockedPollOperations.contains(MovieNightPollOperationKey($0)) && $0.sourceRemoved != true
            }
        }
    }

    /// Poll creation precedes ballots in this pass. Each independent member's
    /// ballot has its own conditional chain and its own exact ACK token.
    func sendPolls(groupID: String) async throws {
        let snapshot = pendingPollSaves.filter { $0.value.groupID == groupID }
        let keys = snapshot.keys.sorted {
            if $0.recordType != $1.recordType { return $0.recordType.rawValue < $1.recordType.rawValue }
            return $0.recordID < $1.recordID
        }
        for key in keys {
            guard let sent = snapshot[key], sent.records.allSatisfy({
                !blockedPollOperations.contains(MovieNightPollOperationKey($0)) && $0.sourceRemoved != true
            }) else { continue }
            activePollOperationIDs = Set(sent.records.map(MovieNightPollOperationKey.init))
            guard let authority = try await pollDeliveryAuthority(sent.records, groupID: groupID) else {
                activePollOperationIDs.removeAll()
                continue
            }
            let isCurrent: @MainActor () -> Bool = { [weak self] in
                guard let self, let current = self.pendingPollSaves[key] else { return false }
                return authority.isCurrent && sent.records.allSatisfy { sentRecord in
                    !self.blockedPollOperations.contains(MovieNightPollOperationKey(sentRecord)) &&
                    current.records.contains { latest in latest.id == sentRecord.id && latest.sourceRemoved != true }
                }
            }
            guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
            try await cloudStore.savePollChanges(sent.records, isCurrent: isCurrent)
            guard isCurrent(), !Task.isCancelled else { throw MovieNightPollError.invalidContext }
            // A new accepted mutation may have arrived while the conditional
            // save was pending. Its token owns both queue and receipt cleanup.
            if pendingPollSaves[key]?.token == sent.token {
                try dirtyJournal.removeConfirmed(recordType: key.recordType, recordId: key.recordID,
                    matchingToken: sent.token, groupId: groupID)
                pendingPollSaves.removeValue(forKey: key)
                pollDidSync(groupID, Set(sent.records.map(\.id)))
                publishPendingCount(for: groupID)
            }
            activePollOperationIDs.removeAll()
        }
    }

    private func pollDeliveryAuthority(_ records: [MovieNightPollRecord], groupID: String) async throws -> MovieNightPlanningAuthority? {
        do {
            guard !records.isEmpty, let pollAdmission else { throw MovieNightPollError.invalidContext }
            let authority = try await pollAdmission(records)
            guard authority.isCurrent, authority.context.groupId == groupID,
                  records.allSatisfy({ $0.groupID == groupID && $0.actorID == authority.actorID && $0.sourceRemoved != true }) else {
                throw MovieNightPollError.invalidContext
            }
            return authority
        } catch MovieNightPollError.invalidContext {
            blockedPollOperations.formUnion(records.map(MovieNightPollOperationKey.init))
            batchDidFail(MovieNightPollError.invalidContext, groupID)
            return nil
        } catch MovieNightPollError.permissionDenied {
            blockedPollOperations.formUnion(records.map(MovieNightPollOperationKey.init))
            batchDidFail(MovieNightPollError.permissionDenied, groupID)
            return nil
        } catch MovieNightPlanningError.invalidContext {
            blockedPollOperations.formUnion(records.map(MovieNightPollOperationKey.init))
            batchDidFail(MovieNightPollError.invalidContext, groupID)
            return nil
        } catch MovieNightPlanningError.permissionDenied {
            blockedPollOperations.formUnion(records.map(MovieNightPollOperationKey.init))
            batchDidFail(MovieNightPollError.permissionDenied, groupID)
            return nil
        }
    }

    func recordPollDeliveryFailure(_ error: Error) {
        for id in activePollOperationIDs {
            pollRetryCounts[id, default: 0] += 1
            if error is MovieNightPollError || error is MovieNightPlanningError || pollRetryCounts[id, default: 0] >= 3 {
                blockedPollOperations.insert(id)
            }
        }
        activePollOperationIDs.removeAll()
    }
}
