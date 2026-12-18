import Foundation

extension MovieSearchViewModel {
    var discoveryPresentationIsCurrent: Bool {
        guard currentDiscoveryInput != nil, isCurrent(context: discoveryContext) else { return false }
        if let binding = discoveryBinding {
            guard let filters = discoveryRead?.key ?? pendingFilterKey else { return false }
            return binding.filtersAreCurrent(filters)
        }
        return discoveryInputProvider.map { $0() == currentDiscoveryInput } ?? true
    }

    var discoveryRows: [MovieDiscoveryShelfState] {
        guard discoveryPresentationIsCurrent else { return [] }
        let date = dependencies.now()
        return dependencies.discovery.kinds.compactMap { kind in
            guard var row = discoveryStates[kind]?.visible(at: date) else { return nil }
            if kind == .personalizedRecommendations, let binding = discoveryBinding {
                if discoveryRead == nil, pendingFilterKey != nil {
                    return MovieDiscoveryShelfState(kind: kind, subtitle: nil, phase: .loading)
                }
                guard let read = discoveryRead, binding.permitsControls(read) else { return nil }
                if read.personalIssue != nil {
                    return MovieDiscoveryShelfState(kind: kind, subtitle: nil, phase: .empty)
                }
                // A store publication may precede the observer that schedules
                // the new projection. Never render a row for the old snapshot.
                let feedback = discoveryFeedback
                guard feedback.isReady else {
                    return MovieDiscoveryShelfState(kind: kind, subtitle: nil, phase: .loading)
                }
                if row.value != nil, club.displayed?.job.key != read.key || club.displayed?.job.feedback != feedback {
                    row.value = nil
                    row.errorMessage = nil
                    row.phase = discoveryIsVisible && !isSuspended ? .loading : .idle
                    return row
                }
                row.value = row.value?.presenting(clubMode)
            }
            return row
        }
    }

    var discoveryShelves: [MovieDiscoveryShelf] {
        discoveryRows.compactMap { row in
            row.value != nil || row.phase == .failed ? row.shelf : nil
        }
    }

    var isLoadingDiscovery: Bool { discoveryRows.contains(where: \.isBusy) }
    var discoveryError: String? {
        guard !discoveryShelves.contains(where: \.hasVisibleContent) else { return nil }
        return discoveryRows.compactMap(\.errorMessage).first
    }

    var discoveryNeedsRevalidation: Bool {
        discoveryRows.contains { $0.wasInterrupted || $0.revalidationPending }
    }

    func setDiscoveryVisible(_ visible: Bool) {
        if !visible, discoveryIsVisible || !discoveryTasks.isEmpty || club.task != nil { cancelDiscoveryWork() }
        discoveryIsVisible = visible
    }

    func prepareDiscovery(input: MovieSearchDiscoveryInput, request: MovieDiscoveryRequest) {
        guard currentDiscoveryInput != input else { return }
        if let previous = currentDiscoveryInput, previous.hasSameFilters(as: input),
           dependencies.discovery.kinds.contains(.personalizedRecommendations) {
            if previous.seedIDs != input.seedIDs { retireClubRow() }
            currentDiscoveryInput = input
            return
        }
        invalidateDiscovery()
        currentDiscoveryInput = input
        discoveryContext = currentContext
        discoveryStates = Dictionary(uniqueKeysWithValues: dependencies.discovery.kinds.map { kind in
            (kind, MovieDiscoveryShelfState(kind: kind,
                subtitle: kind.subtitle(regionCode: request.regionCode, seedTitle: nil)))
        })
    }

    func retireClubRow() {
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        discoveryTasks.removeValue(forKey: kind)?.cancel()
        discoveryTokens[kind] = nil
        discoveryWaiters[kind] = nil
        club.reset()
        discoveryStates[kind] = MovieDiscoveryShelfState(kind: kind, subtitle: kind.subtitle(
            regionCode: currentDiscoveryInput?.regionCode, seedTitle: nil))
    }

    var acceptsVisibleDiscovery: Bool {
        discoveryIsVisible && !isSuspended && discoverySceneIsActive
            && shouldShowDiscovery(query: query, isSearchFieldFocused: false)
            && (discoveryVisibilityProvider?() ?? true)
    }

    func acceptsDiscovery(kind: MovieDiscoveryShelfKind, token: UUID, epoch: UUID,
                          input: MovieSearchDiscoveryInput, context: MovieRatingWriteContext?) -> Bool {
        if kind == .personalizedRecommendations, let binding = discoveryBinding {
            guard let read = discoveryRead, read.personalIssue == nil, binding.permitsClub(read.key) else { return false }
        }
        return activeDiscoveryToken == epoch && discoveryTokens[kind] == token
            && currentDiscoveryInput?.accepts(input, for: kind) == true && isCurrent(context: context)
            && discoveryPresentationIsCurrent && acceptsVisibleDiscovery && !Task.isCancelled
    }

    func finishDiscovery(kind: MovieDiscoveryShelfKind, token: UUID) {
        guard discoveryTokens[kind] == token else { return }
        discoveryTasks[kind] = nil
        discoveryTokens[kind] = nil
        if kind == .personalizedRecommendations, discoveryBinding != nil {
            club.row?.interrupt()
            if club.task == nil { discoveryStates[kind]?.interrupt() }
        } else {
            discoveryStates[kind]?.interrupt()
        }
    }
}
