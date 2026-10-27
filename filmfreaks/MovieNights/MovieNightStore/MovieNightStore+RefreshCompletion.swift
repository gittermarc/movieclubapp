import Foundation

extension MovieNightStore {
    func refreshFromCloud(groupId: String?, force: Bool = false, waitForCurrentRefresh: Bool = false) async {
        if let performAppRefresh {
            guard let context = contextProvider?() ?? activeContext,
                  CloudKitRouting.normalizedGroupId(context.groupId) == CloudKitRouting.normalizedGroupId(groupId),
                  contextProvider.map({ $0() == context }) ?? true else { return }
            await performAppRefresh(context, force || waitForCurrentRefresh)
            return
        }
        let context = activeContext.flatMap { $0.groupId == groupId ? $0 : nil }
        _ = await performRefresh(
            groupId: groupId, context: context, force: force,
            isAppOwned: false, waitForCurrentRefresh: waitForCurrentRefresh
        )
    }

    func refreshFromCloudResult(context: MovieRatingWriteContext, force: Bool = true) async -> DomainRefreshResult {
        guard currentRefreshContext(context) else { return .superseded }
        return await performRefresh(groupId: context.groupId, context: context, force: force, isAppOwned: true)
    }

    private func performRefresh(
        groupId: String?, context: MovieRatingWriteContext?, force: Bool,
        isAppOwned: Bool, waitForCurrentRefresh: Bool = true
    ) async -> DomainRefreshResult {
        guard useCloud || injectedCloudReader != nil else { return .skipped }
        guard let gid = CloudKitRouting.normalizedGroupId(groupId) else { return .skipped }
        if let contextProvider,
           activeContext != contextProvider() || CloudKitRouting.normalizedGroupId(contextProvider().groupId) != gid {
            return .superseded
        }
        let key = MovieNightRefreshKey(
            groupId: gid, context: context, activationRevision: activationRevision,
            sessionID: refreshSessionID, routingRevision: GroupContextStore.revision(defaults: defaults),
            isAppOwned: isAppOwned
        )
        ensureSyncMetaLoaded(forGroupId: gid)
        if let task = initialLoadTask { await task.value }
        guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
        if isRefreshingFromCloud, !waitForCurrentRefresh { return .skipped }
        while isRefreshingFromCloud {
            guard await cloudRefreshCompletion.wait(), refreshIsCurrent(key) else { return .superseded }
            if isAppOwned, let receipt = refreshReceipt, receipt.satisfies(key) { return receipt.result }
        }
        guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
        if CloudKitRouting.requiresGroupContext(for: gid),
           GroupContextStore.context(forGroupId: gid, defaults: defaults)
            .map({ $0.id == gid && GroupDiscoveryValidation.isValid($0) }) != true {
            reminderDomainDidChange?(.nightReadFailed(groupID: gid))
            return .failure(CloudKitRoutingError.groupContextNotReady(groupId: gid))
        }
        if !force, let last = lastRefreshAtByGroup[gid], Date().timeIntervalSince(last) < minRefreshInterval,
           refreshReceipt?.satisfies(key) == true, refreshReceipt?.result == .succeeded { return .succeeded }

        isRefreshingFromCloud = true
        beginSync()
        var result: DomainRefreshResult = .superseded
        defer {
            refreshReceipt = MovieNightRefreshReceipt(key: key, result: result)
            isRefreshingFromCloud = false
            cloudRefreshCompletion.finish()
            endSync()
        }
        do {
            await persistenceTask?.value
            let persisted = try await persistence.loadConfirmed()
            guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
            try mergePersistedCompletions(persisted, groupId: gid)
            restorePlanningSeeds(persisted)
            adoptPollSnapshot(persisted)
            restorePollSeeds(persisted)
            let reader: (any MovieNightCloudReading)?
            if let injectedCloudReader { reader = injectedCloudReader }
            else { reader = cloudStore }
            guard let reader else { return .skipped }
            let readPermit = MovieNightCompletionPermit()
            let permitKey = "read." + UUID().uuidString
            pollPermits[permitKey] = readPermit
            defer { pollPermits.removeValue(forKey: permitKey) }
            let migrationKey = MovieNightPollBackfill.key(groupID: gid, defaults: defaults)
            let needsBackfill = reader.supportsMovieNightPolls &&
                (pollBackfillVersions[migrationKey] ?? 0) < MovieNightPollBackfill.version
            var pollBatches: [MovieNightPollCloudBatch] = []
            var pollFailure: Error?
            var commitToken: (@MainActor () -> Void)?
            if needsBackfill {
                do {
                    let backfill = try await reader.fetchMovieNightPollBackfill(forGroupId: gid)
                    guard refreshIsCurrent(key), readPermit.isValid, !Task.isCancelled else { return .superseded }
                    guard backfill.isFullSnapshot else { throw MovieNightPollCloudProblem.unavailable }
                    pollBatches.append(backfill)
                } catch {
                    guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                    pollFailure = error
                }
            }
            var domainAccepted = true
            // Zone deltas confirm the persisted baseline. A legacy full read
            // preserves local-only cache entries, so only returned IDs gain
            // fresh source authority from that read.
            var confirmedEventIDs: Set<UUID>?
            var pollRead: MovieNightPollCloudRead = .notRequested
            if GroupContextStore.context(forGroupId: gid, defaults: defaults) != nil {
                let changes = try await reader.fetchMovieNightChanges(forGroupId: gid)
                guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                domainAccepted = applyCloudChanges(changes, groupId: gid)
                pollRead = changes.pollRead
                commitToken = changes.commitToken
            } else {
                let snapshot = try await reader.fetchMovieNightSnapshot(forGroupId: gid)
                guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
                domainAccepted = applyCloudSnapshot(snapshot, groupId: gid)
                confirmedEventIDs = Set(snapshot.events.map(\.id))
                pollRead = snapshot.pollRead
            }
            eventCloudReadByGroup[gid] = domainAccepted ? .succeeded : .failure(MovieNightCompletionError.conflict)
            if reader.supportsMovieNightPolls {
                switch pollRead {
                case .complete(let batch): pollBatches.append(batch)
                case .failed(let problem): pollFailure = problem
                case .notRequested: pollFailure = MovieNightPollCloudProblem.unavailable
                }
            }
            guard refreshIsCurrent(key), readPermit.isValid, !Task.isCancelled else { return .superseded }
            let batch = reader.supportsMovieNightPolls && pollFailure == nil
                ? MovieNightPollReadMerge.combined(pollBatches) : nil
            try await commitMovieNightRead(pollBatch: batch, groupID: gid,
                backfillKey: needsBackfill && pollFailure == nil ? migrationKey : nil, permit: readPermit)
            guard refreshIsCurrent(key), readPermit.isValid, !Task.isCancelled else { return .superseded }
            if let pollFailure {
                pollIssuesByGroup[gid] = pollFailure.localizedDescription
                pollCloudReadByGroup[gid] = .failure(pollFailure)
                throw pollFailure
            }
            pollCloudReadByGroup[gid] = reader.supportsMovieNightPolls ? .succeeded : .skipped
            clearResolvedPollReadIssue(groupID: gid)
            guard domainAccepted else { throw MovieNightCompletionError.conflict }
            commitToken?()
            lastRefreshAtByGroup[gid] = Date()
            markCloudSyncSuccess(forGroupId: gid)
            result = .succeeded
            reminderDomainDidChange?(.nightRead(groupID: gid, context: context,
                activationID: activationRevision, sessionID: refreshSessionID,
                events: eventsByGroup[gid] ?? [], responses: responsesByGroup[gid] ?? [],
                confirmedEventIDs: confirmedEventIDs))
        } catch {
            guard refreshIsCurrent(key), !Task.isCancelled else { return .superseded }
            markCloudSyncFailure(error, forGroupId: gid)
            result = .failure(error)
            reminderDomainDidChange?(.nightReadFailed(groupID: gid))
        }
        return result
    }

    private func currentRefreshContext(_ context: MovieRatingWriteContext) -> Bool {
        activeContext == context && (contextProvider.map({ $0() == context }) ?? true)
    }

    private func refreshIsCurrent(_ key: MovieNightRefreshKey) -> Bool {
        activationRevision == key.activationRevision && refreshSessionID == key.sessionID &&
            GroupContextStore.revision(defaults: defaults) == key.routingRevision &&
            (contextProvider.map { provider in
                let current = provider()
                return activeContext == current && CloudKitRouting.normalizedGroupId(current.groupId) == key.groupId
            } ?? true) &&
            (key.context.map { currentRefreshContext($0) } ?? true)
    }
}
