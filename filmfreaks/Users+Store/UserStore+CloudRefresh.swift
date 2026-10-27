import Foundation

extension UserStore {
    /// Compatibility policy: waiting requests a new pass after the current pass.
    func refreshFromCloud(force: Bool = false, waitForCurrentRefresh: Bool = false) async {
        if let performAppRefresh {
            guard let context = contextProvider?() ?? activeRefreshContext,
                  CloudKitRouting.normalizedGroupId(currentGroupId) == CloudKitRouting.normalizedGroupId(context.groupId),
                  contextProvider.map({ $0() == context }) ?? true else { return }
            await performAppRefresh(context, force || waitForCurrentRefresh)
            return
        }
        _ = await performMemberRefresh(
            context: activeRefreshContext, force: force,
            isAppOwned: false, waitForCurrentRefresh: waitForCurrentRefresh
        )
    }

    /// App work joins an already appropriate app pass. An earlier legacy pass is
    /// awaited first, then one app-owned successor is shared by all app callers.
    func refreshFromCloudResult(context: MovieRatingWriteContext, force: Bool = true) async -> DomainRefreshResult {
        guard isCurrentRefreshContext(context) else { return .superseded }
        return await performMemberRefresh(context: context, force: force, isAppOwned: true)
    }

    private func performMemberRefresh(
        context: MovieRatingWriteContext?, force: Bool, isAppOwned: Bool,
        waitForCurrentRefresh: Bool = true
    ) async -> DomainRefreshResult {
        guard useCloud || injectedMemberReader != nil else { return .skipped }
        guard let gid = CloudKitRouting.normalizedGroupId(currentGroupId) else { return .skipped }
        if let contextProvider, activeRefreshContext != contextProvider() { return .superseded }
        let key = MemberRefreshKey(
            groupId: gid, activationID: groupActivationID, context: context,
            sessionID: refreshSessionID, routingRevision: GroupContextStore.revision(defaults: defaults),
            isAppOwned: isAppOwned
        )
        guard memberRefreshIsCurrent(key) else { return .superseded }
        if isRefreshingFromCloud, !waitForCurrentRefresh { return .skipped }
        while isRefreshingFromCloud {
            guard await cloudRefreshCompletion.wait(), memberRefreshIsCurrent(key) else { return .superseded }
            if isAppOwned, let receipt = memberRefreshReceipt, receipt.satisfies(key) { return receipt.result }
        }
        guard memberRefreshIsCurrent(key), !Task.isCancelled else { return .superseded }
        if CloudKitRouting.requiresGroupContext(for: gid),
           GroupContextStore.context(forGroupId: gid, defaults: defaults)
            .map({ $0.id == gid && GroupDiscoveryValidation.isValid($0) }) != true {
            reminderDomainDidChange?(.memberReadFailed(groupID: gid))
            return .failure(CloudKitRoutingError.groupContextNotReady(groupId: gid))
        }
        if !force, let last = lastRefreshAt, Date().timeIntervalSince(last) < minRefreshInterval,
           memberRefreshReceipt?.satisfies(key) == true, memberRefreshReceipt?.result == .succeeded { return .succeeded }

        isRefreshingFromCloud = true
        beginCloudSync()
        var result: DomainRefreshResult = .superseded
        defer {
            memberRefreshReceipt = MemberRefreshReceipt(key: key, result: result)
            endCloudSync()
            isRefreshingFromCloud = false
            cloudRefreshCompletion.finish()
        }
        // Keep the writer pipeline independent from ownership of the read pass.
        flushPendingMemberCloudChanges()
        do {
            let reader: any MemberCloudReading = injectedMemberReader ?? cloudStore
            let members = try await reader.fetchMembers(forGroupId: gid)
            guard memberRefreshIsCurrent(key), !Task.isCancelled else { return .superseded }
            let resolvedMembers = membersApplyingPendingCloudChanges(members, groupId: gid)
            if !resolvedMembers.isEmpty {
                applyCloudUsers(members: resolvedMembers, groupId: gid)
            } else if !users.isEmpty {
                // Preserve the existing local-first initial member seed/outbox rule.
                for user in users { queueMemberUpsertForCloud(user) }
                flushPendingMemberCloudChanges()
            }
            lastRefreshAt = Date()
            recordCloudSyncSuccess(forGroupId: gid)
            result = .succeeded
            // Deliberately use the actual read plus already accepted local
            // mutations, before fallback cache seeding. Empty is still empty.
            reminderDomainDidChange?(.memberRead(groupID: gid, context: context,
                activationID: groupActivationID, sessionID: refreshSessionID,
                memberIDs: Set(resolvedMembers.map(\.id)),
                memberNames: Dictionary(resolvedMembers.map { ($0.id, $0.name) },
                    uniquingKeysWith: { _, latest in latest })))
        } catch {
            guard memberRefreshIsCurrent(key), !Task.isCancelled else { return .superseded }
            recordCloudSyncError(error, forGroupId: gid)
            result = .failure(error)
            reminderDomainDidChange?(.memberReadFailed(groupID: gid))
        }
        return result
    }

    private func isCurrentRefreshContext(_ context: MovieRatingWriteContext) -> Bool {
        activeRefreshContext == context &&
            CloudKitRouting.normalizedGroupId(currentGroupId) == CloudKitRouting.normalizedGroupId(context.groupId) &&
            (contextProvider.map({ $0() == context }) ?? true)
    }

    private func memberRefreshIsCurrent(_ key: MemberRefreshKey) -> Bool {
        key.activationID == groupActivationID && key.sessionID == refreshSessionID &&
            key.routingRevision == GroupContextStore.revision(defaults: defaults) &&
            CloudKitRouting.normalizedGroupId(currentGroupId) == key.groupId &&
            (contextProvider.map { activeRefreshContext == $0() } ?? true) &&
            (key.context.map { isCurrentRefreshContext($0) } ?? true)
    }
}
