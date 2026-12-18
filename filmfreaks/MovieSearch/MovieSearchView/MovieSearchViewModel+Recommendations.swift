import Foundation

extension MovieSearchViewModel {
    func loadDiscoveryIfNeeded(
        query: String,
        isSearchFieldFocused: Bool,
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>,
        regionCode: String?,
        preferredProviderIDs: Set<Int> = [],
        force: Bool = false,
        kind: MovieDiscoveryShelfKind? = nil
    ) async {
        if discoveryBinding != nil {
            await loadBoundDiscoveryIfNeeded(isSearchFieldFocused: isSearchFieldFocused, force: force, kind: kind)
            return
        }
        let request = discoveryRequest(localWatchedKeys: localWatchedKeys, localBacklogKeys: localBacklogKeys,
                                       regionCode: regionCode, preferredProviderIDs: preferredProviderIDs)
        let input = MovieSearchDiscoveryInput(request: request)
        prepareDiscovery(input: input, request: request)
        let visible = shouldShowDiscovery(query: query, isSearchFieldFocused: isSearchFieldFocused) && !isSuspended
        setDiscoveryVisible(visible)
        guard visible, isCurrent(context: currentContext), discoveryPresentationIsCurrent, !Task.isCancelled else { return }
        await loadRows(request: request, input: input, force: force, kind: kind)
    }

    func loadRows(request: MovieDiscoveryRequest, input: MovieSearchDiscoveryInput,
                  force: Bool, kind: MovieDiscoveryShelfKind?) async {
        var kinds = dependencies.discovery.kinds.filter { kind == nil || $0 == kind }
        if let binding = discoveryBinding, let read = discoveryRead,
           read.personalIssue != nil || !binding.permitsClub(read.key) {
            kinds.removeAll { $0 == .personalizedRecommendations }
            if club.row != nil || discoveryTasks[.personalizedRecommendations] != nil { retireClubRow() }
        }
        let includesClub = discoveryBinding != nil && kinds.contains(.personalizedRecommendations)
        if includesClub && club.row == nil { club.row = discoveryStates[.personalizedRecommendations] }
        let waiter = UUID()
        var pending: [Task<Void, Never>] = []
        for shelfKind in kinds {
            discoveryWaiters[shelfKind] = waiter
            if !force, let task = discoveryTasks[shelfKind] {
                pending.append(task)
                continue
            }
            let current = shelfKind == .personalizedRecommendations && includesClub
                ? club.row : discoveryStates[shelfKind]
            guard let state = current, force || state.needsAutomaticLoad(at: dependencies.now()) else { continue }
            let refresh = force || (state.wasInterrupted && state.revalidationPending)
            pending.append(startDiscovery(kind: shelfKind, request: request, input: input, force: refresh))
        }
        if club.row != nil { projectClub() }
        let attempt = club.attempt
        let waiting = pending
        let key = discoveryRead?.key
        let ownedKinds = kinds
        let cancellationTokens = Dictionary(uniqueKeysWithValues: kinds.compactMap { kind in
            discoveryTokens[kind].map { (kind, $0) }
        })
        await withTaskCancellationHandler {
            for task in waiting { await task.value }
            if includesClub, club.attempt == attempt, !Task.isCancelled {
                await club.task?.value
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                guard let self else { return }
                for kind in ownedKinds where self.discoveryWaiters[kind] == waiter {
                    if let token = cancellationTokens[kind], self.discoveryTokens[kind] == token {
                        self.discoveryTasks[kind]?.cancel()
                        self.finishDiscovery(kind: kind, token: token)
                    }
                    if includesClub && kind == .personalizedRecommendations {
                        self.cancelClubWait(attempt: attempt, key: key)
                    }
                }
            }
        }
    }

    private func startDiscovery(kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest,
                                input: MovieSearchDiscoveryInput, force: Bool) -> Task<Void, Never> {
        discoveryTasks[kind]?.cancel()
        let token = UUID()
        let epoch = activeDiscoveryToken
        let context = currentContext
        let client = dependencies.discovery
        discoveryTokens[kind] = token
        if kind == .personalizedRecommendations && discoveryBinding != nil {
            club.cancelProjection()
            club.attempt = token
            club.row?.begin(at: dependencies.now(), force: force)
        } else {
            discoveryStates[kind]?.begin(at: dependencies.now(), force: force)
        }
        let operation = Task { @MainActor [weak self] in
            defer { self?.finishDiscovery(kind: kind, token: token) }
            guard self != nil, !Task.isCancelled else { return }
            // A profile may have changed between scheduling and start.
            // Reuse a pending flight only if the public plan still matches.
            let current: MovieDiscoveryRequest
            if kind == .personalizedRecommendations, self?.discoveryBinding != nil {
                guard let self,
                      await self.synchronizeLiveRead(for: kind, input: input, token: token, epoch: epoch),
                      self.acceptsDiscovery(kind: kind, token: token, epoch: epoch, input: input, context: context),
                      let read = self.discoveryRead else { return }
                current = read.request
            } else {
                current = request
            }
            let stream = await client.events(current, [kind], force)
            for await event in stream {
                guard let self, !Task.isCancelled,
                      await self.synchronizeLiveRead(for: kind, input: input, token: token, epoch: epoch),
                      self.acceptsDiscovery(kind: kind, token: token, epoch: epoch, input: input, context: context) else { break }
                guard event.kind == kind else { continue }
                if kind == .personalizedRecommendations && self.discoveryBinding != nil {
                    self.club.row?.apply(event, at: self.dependencies.now())
                    if case .cancelled = event {
                        self.club.interrupt()
                        self.discoveryStates[kind]?.interrupt()
                    } else {
                        self.projectClub()
                    }
                } else {
                    self.discoveryStates[kind]?.apply(event, at: self.dependencies.now())
                }
                if case .cancelled = event { break }
            }
        }
        discoveryTasks[kind] = operation
        return operation
    }

    func loadRecommendationsIfNeeded(
        query: String,
        isSearchFieldFocused: Bool,
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>,
        regionCode: String? = nil,
        force: Bool = false
    ) async {
        await loadDiscoveryIfNeeded(query: query, isSearchFieldFocused: isSearchFieldFocused,
            localWatchedKeys: localWatchedKeys, localBacklogKeys: localBacklogKeys,
            regionCode: regionCode, force: force)
    }
}
