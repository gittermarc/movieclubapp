import Foundation

nonisolated struct GoalsRefreshKey: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let activationRevision: UUID
    let sessionID: UUID
    let routingRevision: UUID
}

extension GoalsStore {
    /// Both callers and failures receive the outcome of the actual shared read.
    func syncFromCloudResult(context: MovieRatingWriteContext) async -> DomainRefreshResult {
        guard isCurrent(context), !Task.isCancelled else { return .superseded }
        let key = GoalsRefreshKey(
            context: context, activationRevision: activationRevision,
            sessionID: refreshSessionID, routingRevision: GroupContextStore.revision(defaults: userDefaults)
        )
        while let task = refreshTask {
            let matching = refreshKey == key
            let id = refreshID
            let result = await task.value
            if refreshID == id { refreshTask = nil; refreshID = nil; refreshKey = nil }
            guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
            if matching { return result }
        }
        guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
        if let gid = CloudKitRouting.normalizedGroupId(context.groupId),
           CloudKitRouting.requiresGroupContext(for: gid),
           GroupContextStore.context(forGroupId: gid, defaults: userDefaults)
            .map({ $0.id == gid && GroupDiscoveryValidation.isValid($0) }) != true {
            return .failure(CloudKitRoutingError.groupContextNotReady(groupId: gid))
        }
        let id = UUID()
        let yearlyAtStart = yearlyRevision, customAtStart = customRevision
        let yearlyWriteWasPending = hasPendingYearlyWrites(groupId: context.groupId)
        let customWriteWasPending = hasPendingCustomWrites(groupId: context.groupId)
        refreshID = id
        refreshKey = key
        let task = Task { [weak self] () -> DomainRefreshResult in
            guard let self, self.refreshIsCurrent(key),
                  self.beginSync(context: context, revision: key.activationRevision) else { return .superseded }
            defer { self.endSync(context: context, revision: key.activationRevision) }
            do {
                let yearly = try await self.cloudStore.fetchGoals(forGroupId: context.groupId)
                guard self.refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                let custom = try await self.cloudStore.fetchCustomGoals(forGroupId: context.groupId)
                guard self.refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                if self.yearlyRevision == yearlyAtStart, !yearlyWriteWasPending,
                   !self.hasPendingYearlyWrites(groupId: context.groupId) {
                    self.applyRemoteYearly(yearly, groupId: context.groupId)
                }
                if self.customRevision == customAtStart, !customWriteWasPending,
                   !self.hasPendingCustomWrites(groupId: context.groupId) {
                    self.applyRemoteCustom(custom, groupId: context.groupId)
                }
                return .succeeded
            } catch {
                guard self.refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                return .failure(error)
            }
        }
        refreshTask = task
        let result = await task.value
        if refreshID == id { refreshTask = nil; refreshID = nil; refreshKey = nil }
        guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
        return result
    }

    private func refreshIsCurrent(_ key: GoalsRefreshKey) -> Bool {
        isCurrent(key.context) && activationRevision == key.activationRevision &&
            refreshSessionID == key.sessionID &&
            GroupContextStore.revision(defaults: userDefaults) == key.routingRevision
    }
}
