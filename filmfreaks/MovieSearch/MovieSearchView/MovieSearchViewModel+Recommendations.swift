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
        let request = discoveryRequest(localWatchedKeys: localWatchedKeys, localBacklogKeys: localBacklogKeys,
                                       regionCode: regionCode, preferredProviderIDs: preferredProviderIDs)
        let input = MovieSearchDiscoveryInput(request: request)
        prepareDiscovery(input: input, request: request)
        let visible = shouldShowDiscovery(query: query, isSearchFieldFocused: isSearchFieldFocused) && !isSuspended
        setDiscoveryVisible(visible)
        guard visible, isCurrent(context: currentContext), discoveryPresentationIsCurrent, !Task.isCancelled else { return }

        let kinds = dependencies.discovery.kinds.filter { kind == nil || $0 == kind }
        var pending: [Task<Void, Never>] = []
        for shelfKind in kinds {
            if !force, let task = discoveryTasks[shelfKind] {
                pending.append(task)
                continue
            }
            guard let state = discoveryStates[shelfKind], force || state.needsAutomaticLoad(at: dependencies.now()) else { continue }
            let refresh = force || (state.wasInterrupted && state.revalidationPending)
            pending.append(startDiscovery(kind: shelfKind, request: request, input: input, force: refresh))
        }
        let waiting = pending
        let cancellationTokens = Dictionary(uniqueKeysWithValues: kinds.compactMap { kind in
            discoveryTokens[kind].map { (kind, $0) }
        })
        await withTaskCancellationHandler {
            for task in waiting { await task.value }
        } onCancel: {
            for task in waiting { task.cancel() }
            Task { @MainActor [weak self] in
                for (kind, token) in cancellationTokens { self?.finishDiscovery(kind: kind, token: token) }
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
        discoveryStates[kind]?.begin(at: dependencies.now(), force: force)
        let operation = Task { @MainActor [weak self] in
            defer { self?.finishDiscovery(kind: kind, token: token) }
            guard !Task.isCancelled else { return }
            let stream = await client.events(request, [kind], force)
            for await event in stream {
                guard let self, !Task.isCancelled,
                      self.acceptsDiscovery(kind: kind, token: token, epoch: epoch, input: input, context: context) else { break }
                guard event.kind == kind else { continue }
                self.discoveryStates[kind]?.apply(event, at: self.dependencies.now())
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
