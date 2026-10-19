import Foundation

extension MovieSearchViewModel {
    var discoveryPresentationIsCurrent: Bool {
        guard currentDiscoveryInput != nil, isCurrent(context: discoveryContext) else { return false }
        return discoveryInputProvider.map { $0() == currentDiscoveryInput } ?? true
    }

    var discoveryRows: [MovieDiscoveryShelfState] {
        guard discoveryPresentationIsCurrent else { return [] }
        let date = dependencies.now()
        return dependencies.discovery.kinds.compactMap { discoveryStates[$0]?.visible(at: date) }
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
        if !visible, discoveryIsVisible || !discoveryTasks.isEmpty { cancelDiscoveryWork() }
        discoveryIsVisible = visible
    }

    func prepareDiscovery(input: MovieSearchDiscoveryInput, request: MovieDiscoveryRequest) {
        guard currentDiscoveryInput != input else { return }
        invalidateDiscovery()
        currentDiscoveryInput = input
        discoveryContext = currentContext
        discoveryStates = Dictionary(uniqueKeysWithValues: dependencies.discovery.kinds.map { kind in
            (kind, MovieDiscoveryShelfState(kind: kind,
                subtitle: kind.subtitle(regionCode: request.regionCode, seedTitle: nil)))
        })
    }

    func acceptsDiscovery(kind: MovieDiscoveryShelfKind, token: UUID, epoch: UUID,
                          input: MovieSearchDiscoveryInput, context: MovieRatingWriteContext?) -> Bool {
        activeDiscoveryToken == epoch && discoveryTokens[kind] == token
            && currentDiscoveryInput == input && isCurrent(context: context)
            && discoveryPresentationIsCurrent && discoveryIsVisible && !isSuspended
            && query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && results.isEmpty && !isLoading && (discoveryVisibilityProvider?() ?? true)
    }

    func finishDiscovery(kind: MovieDiscoveryShelfKind, token: UUID) {
        guard discoveryTokens[kind] == token else { return }
        discoveryTasks[kind] = nil
        discoveryTokens[kind] = nil
        discoveryStates[kind]?.interrupt()
    }
}
