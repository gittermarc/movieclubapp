import Foundation

extension MovieNightReminderProcessOwner {
    func prepare(nonOwnedPendingCount: Int) throws -> MovieNightReminderPlan? {
        guard allowsRuntime() else { return nil }
        if accountSuspensionNeedsWrite {
            try ledger.suspendForAccountChange()
            accountSuspensionNeedsWrite = false
        }
        guard nights.isLoaded, nights.localPersistenceError == nil else { return nil }
        try checkInitialCacheContradictions()
        let choices = try preferences.snapshot()
        let trust = try ledger.read()
        // Unknown discovery is not an empty domain plan, and must not erase the
        // last confirmed signatures of currently unselected groups/profiles.
        guard discovery.isCurrent, discovery.ticket == groups.discoveryTicket,
              discovery.account == .available,
              discovery.phase == .loaded || discovery.phase == .partial else { return nil }
        var sources: [MovieNightReminderKey: MovieNightReminderSource] = [:]
        var confirmed: Set<MovieNightReminderKey> = []
        var freshlyProjected: Set<MovieNightReminderKey> = []
        var archivedProjected: Set<MovieNightReminderKey> = []
        for choice in choices {
            let key = choice.key
            if let terminal = terminalSources[key] { sources[key] = terminal; continue }
            if accessIsLost(key.groupID) { sources[key] = .groupAccessLost; continue }
            guard accessIsConfirmed(key.groupID) else { sources[key] = .unresolved(.temporary); continue }
            if failedGroups.contains(key.groupID) {
                sources[key] = .unresolved(.temporary)
            } else if key.groupID == movies.ratingWriteContext.groupId,
                      nights.isRefreshingFromCloud || users.isRefreshingFromCloud {
                sources[key] = .unresolved(.temporary)
            } else if let current = currentSource(choice) {
                sources[key] = current
                freshlyProjected.insert(key)
                if case .available = current { confirmed.insert(key) }
            } else if key.groupID == movies.ratingWriteContext.groupId {
                sources[key] = .unresolved(.notLoaded)
            } else if trust.permits(key), let checkpoint = trust.checkpoints.first(where: {
                $0.key == key && $0.choiceID == choice.choiceID && $0.evidence == choice.evidence
                    && $0.routeSignature == routingSourceSignature(groupID: key.groupID)
            }) {
                sources[key] = .confirmedCheckpoint(checkpoint.evidence)
                archivedProjected.insert(key)
            } else {
                sources[key] = .unresolved(.notLoaded)
            }
        }
        // Persist preference transition before the independent source ledger or
        // any OS action. Ledger failure blocks OS application, never the wish.
        let plan = try preferences.reconcileConfirmed(sources: sources, now: now(),
            nonOwnedPendingCount: nonOwnedPendingCount)
        try ledger.update { value in
            for choice in plan.choices {
                if confirmed.contains(choice.key) || archivedProjected.contains(choice.key) {
                    if confirmed.contains(choice.key), !value.validatedKeys.contains(choice.key) {
                        value.validatedKeys.append(choice.key)
                    }
                    value.checkpoints.removeAll { $0.key == choice.key }
                    if let evidence = choice.evidence, choice.endReason == nil {
                        value.checkpoints.append(.init(key: choice.key, choiceID: choice.choiceID,
                            evidence: evidence, routeSignature: routingSourceSignature(groupID: choice.key.groupID)))
                    }
                } else if freshlyProjected.contains(choice.key) || choice.endReason != nil || failedGroups.contains(choice.key.groupID)
                            || accessIsLost(choice.key.groupID) {
                    value.checkpoints.removeAll { $0.key == choice.key }
                }
            }
        }
        return plan
    }

    func currentSource(_ choice: MovieNightReminderChoice) -> MovieNightReminderSource? {
        currentSource(key: choice.key, memberName: choice.memberName)
    }

    func currentSource(key: MovieNightReminderKey, memberName: String) -> MovieNightReminderSource? {
        guard let night = nightBasis, let member = memberBasis,
              night.groupID == key.groupID, member.groupID == key.groupID,
              night.context == movies.ratingWriteContext, member.context == movies.ratingWriteContext,
              users.currentGroupId == key.groupID, nights.activeContext == movies.ratingWriteContext,
              night.activationID == nights.activationRevision, night.sessionID == nights.refreshSessionID,
              member.activationID == users.groupActivationID, member.sessionID == users.refreshSessionID,
              night.runtimeID == discovery.ticket.runtimeID, member.runtimeID == discovery.ticket.runtimeID,
              night.routingRevision == groups.discoveryTicket.contextRevision,
              member.routingRevision == groups.discoveryTicket.contextRevision,
              nights.isLoaded, nights.localPersistenceError == nil else { return nil }
        if !member.memberIDs.contains(key.memberID) { return .membershipLost }
        if let ids = night.confirmedEventIDs, !ids.contains(key.eventID) { return .unresolved(.missingFacts) }
        return .project(key: key, events: nights.eventsByGroup[key.groupID] ?? [],
            responses: nights.responsesByGroup[key.groupID] ?? [], memberIDs: member.memberIDs,
            groupName: groups.discovery.entry(for: key.groupID)?.context.name ?? movies.currentGroupName ?? key.groupID,
            memberName: users.users.first(where: { $0.id == key.memberID })?.name
                ?? member.memberNames[key.memberID] ?? memberName, read: .complete)
    }

    func accessIsConfirmed(_ groupID: String) -> Bool {
        guard MovieNightCalendarReadAccess.hasValidRoute(groupID: groupID, groups: groups),
              MovieNightCalendarReadAccess.permits(discovery, groupID: groupID) else { return false }
        if UUID(uuidString: groupID) == nil {
            return discovery.phase == .loaded && discovery.owned.isComplete && discovery.shared.isComplete
        }
        return discovery.availability(for: groupID) == .verified
    }

    /// Actual group route identity, independent of request/runtime UUIDs and
    /// display names. This is a source binding, never an account identifier.
    func routingSourceSignature(groupID: String) -> String? {
        let fields: [String]
        if let route = GroupContextStore.context(forGroupId: groupID, defaults: groups.defaults) {
            fields = [groupID, route.scope.rawValue, route.zoneName, route.ownerName]
        } else if UUID(uuidString: groupID) == nil {
            fields = [groupID, "legacy-public"]
        } else { return nil }
        return fields.map { "\($0.utf8.count):\($0)" }.joined()
    }

    func accessIsLost(_ groupID: String) -> Bool {
        guard discovery.isCurrent, discovery.account == .available else { return false }
        if let problem = discovery.problem(for: groupID),
           problem.kind == .missing || problem.kind == .permissionDenied { return true }
        if discovery.entry(for: groupID)?.availability == .unavailable { return true }
        return UUID(uuidString: groupID) != nil && discovery.availability(for: groupID) == .unavailable
    }
}
