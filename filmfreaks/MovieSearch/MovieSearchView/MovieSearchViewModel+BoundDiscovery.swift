import Foundation

extension MovieSearchViewModel {
    @discardableResult
    func bindDiscovery(to collection: MovieSearchCollection, defaults: UserDefaults,
                       feedback: MovieFeedbackStore? = nil) -> Bool {
        if discoveryBinding?.collection !== collection || discoveryBinding?.feedback !== feedback {
            let replaced = perspectives.profile.bind(to: collection.profileGuard) { [weak self] in
                self?.retireProfile()
            }
            if let binding = discoveryBinding, replaced || binding.feedback !== feedback { retireProfile() }
            discoveryBinding = MovieSearchDiscoveryBinding(collection: collection, defaults: defaults,
                    perspectives: perspectives, feedback: feedback) { [weak self] in
                self?.projectClub()
            }
        }
        contextProvider = nil
        discoveryInputProvider = nil
        return updateCollection(context: collection.currentContext, watched: collection.watched,
                                backlog: collection.backlog)
    }

    var discoveryFeedback: MovieFeedbackVisibility {
        guard let feedback = discoveryBinding?.feedback else { return .anonymous }
        guard let context = currentContext else { return .pending }
        let visible = feedback.visibility(for: context)
        guard visible.isReady, discoveryBinding?.collection?.discoveryReader.requiresActiveStores == true else {
            return visible
        }
        guard visible.context?.scope.memberID == perspectives.profile.memberID(for: context) else { return .pending }
        if let member = visible.context, let scope = discoveryRead?.key.scope,
           member.memberActivationID != scope.memberActivationID { return .pending }
        return visible
    }

    func loadBoundDiscoveryIfNeeded(isSearchFieldFocused: Bool, force: Bool = false,
                                    kind: MovieDiscoveryShelfKind? = nil) async {
        guard !Task.isCancelled, let binding = discoveryBinding, let context = currentContext,
              isCurrent(context: context) else { return }
        let visible = shouldShowDiscovery(query: query, isSearchFieldFocused: isSearchFieldFocused)
            && discoverySceneIsActive && !isSuspended && (discoveryVisibilityProvider?() ?? true)
        setDiscoveryVisible(visible)
        guard visible else { return }
        let epoch = activeDiscoveryToken
        let selection = perspectives.generation
        guard let read = await binding.latest(for: context), binding === discoveryBinding,
              !Task.isCancelled, isCurrent(context: context), binding.isCurrent(read.key),
              epoch == activeDiscoveryToken, acceptsVisibleDiscovery else { return }
        if kind == .personalizedRecommendations || (kind == nil && force) {
            guard selection == perspectives.generation else { return }
        }
        adopt(read)
        await loadRows(request: read.request, input: read.input, force: force, kind: kind)
    }

    private func adopt(_ read: MovieSearchDiscoveryRead) {
        prepareDiscovery(input: read.input, request: read.request)
        pendingFilterKey = nil
        // Even when every shelf is fresh, SwiftUI must learn that the
        // collection filters have been checked for the new generation.
        if discoveryRead?.key != read.key { discoveryRead = read }
    }

    /// A response may beat SwiftUI's collection observer. Wait for the
    /// committed store values and accept the response only for its own plan.
    func synchronizeLiveRead(for kind: MovieDiscoveryShelfKind, input: MovieSearchDiscoveryInput,
                             token: UUID, epoch: UUID) async -> Bool {
        guard let binding = discoveryBinding else { return true }
        guard let context = discoveryContext, isCurrent(context: context), acceptsVisibleDiscovery,
              activeDiscoveryToken == epoch, discoveryTokens[kind] == token else { return false }
        if let read = discoveryRead, binding.isCurrent(read.key) { return true }
        guard let read = await binding.latest(for: context), binding === discoveryBinding,
              !Task.isCancelled, acceptsVisibleDiscovery, binding.isCurrent(read.key),
              activeDiscoveryToken == epoch, discoveryTokens[kind] == token,
              read.input.accepts(input, for: kind), isCurrent(context: context) else { return false }
        adopt(read)
        if kind != .personalizedRecommendations, club.row != nil, read.personalIssue == nil { projectClub() }
        return activeDiscoveryToken == epoch && discoveryTokens[kind] == token
    }
}
