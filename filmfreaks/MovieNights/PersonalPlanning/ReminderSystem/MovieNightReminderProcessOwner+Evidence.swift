import Foundation

extension MovieNightReminderProcessOwner {
    func receive(_ evidence: MovieNightReminderDomainEvidence) {
        switch evidence {
        case .nightGroupsChanged(let groupIDs):
            let unselected = groupIDs.filter { $0 != movies.ratingWriteContext.groupId }
            failedNightGroups.formUnion(unselected)
            if !unselected.isEmpty {
                do { try ledger.update { value in
                    value.checkpoints.removeAll { unselected.contains($0.key.groupID) }
                } } catch { sourceIssue = error.localizedDescription }
            }
        case .nightChanged:
            do { try checkInitialCacheContradictions() }
            catch { sourceIssue = error.localizedDescription }
            // Cloud merge publications are provisional until their read and
            // persistence boundary succeeds. Explicit local commits below do
            // not wait for that independent read to finish.
            if !nights.isRefreshingFromCloud { checkpointCurrentSources() }
        case .localEventChanged(let group, let event):
            extendLocalNightBasis(groupID: group, eventID: event)
            latchExplicitLocalEnd(groupID: group, eventID: event)
            checkpointCurrentSources()
        case .membersChanged(let group):
            refreshLocalMemberBasis(groupID: group)
            if !users.isApplyingCloudUpdate { checkpointCurrentSources() }
        case .eventRemoved(let group, let event):
            latch(where: { $0.groupID == group && $0.eventID == event }, source: .removed)
        case .membersRemoved(let group, let ids):
            latch(where: { $0.groupID == group && ids.contains($0.memberID) }, source: .membershipLost)
        case .nightRead(let group, let context, let activation, let session, _, _, let ids):
            guard group == movies.ratingWriteContext.groupId,
                  context == movies.ratingWriteContext, activation == nights.activationRevision,
                  session == nights.refreshSessionID, nights.activeContext == context else { return }
            nightBasis = .init(groupID: group, context: context, activationID: activation,
                sessionID: session, confirmedEventIDs: ids, runtimeID: groups.discoveryTicket.runtimeID,
                routingRevision: groups.discoveryTicket.contextRevision)
            failedNightGroups.remove(group)
            checkpointCurrentSources()
        case .memberRead(let group, let context, let activation, let session, let ids, let names):
            guard group == movies.ratingWriteContext.groupId,
                  context == movies.ratingWriteContext, activation == users.groupActivationID,
                  session == users.refreshSessionID, users.currentGroupId == group else { return }
            memberBasis = .init(groupID: group, context: context, activationID: activation,
                sessionID: session, memberIDs: ids, memberNames: names, runtimeID: groups.discoveryTicket.runtimeID,
                routingRevision: groups.discoveryTicket.contextRevision)
            failedMemberGroups.remove(group)
            // Actual empty member proof is meaningful even if UI preserves seeds.
            latch(where: { $0.groupID == group && !ids.contains($0.memberID) }, source: .membershipLost)
            checkpointCurrentSources()
        case .nightReadFailed(let group):
            if nightBasis?.groupID == group { nightBasis = nil }
            failedNightGroups.insert(group)
            do { try ledger.update { $0.checkpoints.removeAll { $0.key.groupID == group } } }
            catch { sourceIssue = error.localizedDescription }
        case .memberReadFailed(let group):
            if memberBasis?.groupID == group { memberBasis = nil }
            failedMemberGroups.insert(group)
            do { try ledger.update { $0.checkpoints.removeAll { $0.key.groupID == group } } }
            catch { sourceIssue = error.localizedDescription }
        case .nightSourceInvalidated: nightBasis = nil
        case .memberSourceInvalidated: memberBasis = nil
        }
        requestReconcile()
    }

    private func refreshLocalMemberBasis(groupID: String) {
        guard !users.isApplyingCloudUpdate, let basis = memberBasis,
              basis.groupID == groupID, users.currentGroupId == groupID,
              basis.context == movies.ratingWriteContext,
              basis.activationID == users.groupActivationID,
              basis.sessionID == users.refreshSessionID,
              basis.runtimeID == groups.discoveryTicket.runtimeID,
              basis.routingRevision == groups.discoveryTicket.contextRevision else { return }
        memberBasis?.memberIDs = Set(users.users.map(\.id))
        memberBasis?.memberNames = Dictionary(users.users.map { ($0.id, $0.name) },
            uniquingKeysWith: { _, latest in latest })
    }

    private func extendLocalNightBasis(groupID: String, eventID: UUID) {
        guard let basis = nightBasis, basis.groupID == groupID,
              basis.context == movies.ratingWriteContext,
              basis.activationID == nights.activationRevision,
              basis.sessionID == nights.refreshSessionID,
              basis.runtimeID == groups.discoveryTicket.runtimeID,
              basis.routingRevision == groups.discoveryTicket.contextRevision,
              nights.eventsByGroup[groupID]?.contains(where: { $0.id == eventID && $0.groupId == groupID }) == true
        else { return }
        nightBasis?.confirmedEventIDs?.insert(eventID)
    }

    private func latchExplicitLocalEnd(groupID: String, eventID: UUID) {
        guard groupID == movies.ratingWriteContext.groupId,
              nights.activeContext == movies.ratingWriteContext, nights.isLoaded else { return }
        let matches = (nights.eventsByGroup[groupID] ?? []).filter { $0.id == eventID && $0.groupId == groupID }
        guard matches.count == 1, let event = matches.first else { return }
        let reason: MovieNightReminderState
        if let payload = event.completionPayload {
            guard (try? payload.value(eventID: eventID, groupID: groupID)) != nil else { return }
            reason = .completed
        } else if event.status == .cancelled {
            reason = .cancelled
        } else { return }
        // The local commit already confirms this terminal event fact even when
        // an independent roster read is unavailable. No membership is invented.
        let source = MovieNightReminderSource.confirmedCheckpoint(
            MovieNightReminderEvidence(state: reason, term: nil, message: nil))
        latch(where: { $0.groupID == groupID && $0.eventID == eventID }, source: source)
    }

    func receiveDiscovery(_ value: GroupDiscoveryResult) {
        let accountChanged = discovery.ticket.runtimeID != value.ticket.runtimeID
        discovery = value
        if accountChanged || value.account == .noAccount || value.account == .restricted {
            accountDidChange()
            return
        }
        // Definitive negative facts are committed synchronously, so an immediate
        // access round trip cannot resurrect the old opt-in.
        if value.isCurrent, value.account == .available {
            latch(where: { self.accessIsLost($0.groupID) }, source: .groupAccessLost)
        }
        requestReconcile()
    }

    func endAccess(groupID: String) {
        latch(where: { $0.groupID == groupID }, source: .groupAccessLost)
        requestReconcile()
    }

}
