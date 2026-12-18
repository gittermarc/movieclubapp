import Foundation

extension MovieSearchViewModel {
    var perspective: MovieRecommendationPerspective { perspectives.current }

    /// Adopt the choice synchronously. The existing discovery entry point
    /// prepares the new plan off the UI actor and loads just this shelf.
    @discardableResult
    func selectPerspective(_ next: MovieRecommendationPerspective, from cards: MovieSearchClubCards,
                           context: MovieSearchActionContext) -> Bool {
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        guard next != perspective, cards == clubCards, acceptsVisibleDiscovery,
              isCurrent(context: context.writeContext),
              discoveryBinding?.collection?.isCurrent(context) == true,
              discoveryRows.contains(where: { $0.kind == kind }) else { return false }
        let anchor = perspectives.select(next, saving: shelfScrollPositionIDs[kind.rawValue])
        discardRecommendationPresentation()
        shelfScrollPositionIDs[kind.rawValue] = anchor
        return true
    }

    /// Called in willSet. Do not fetch any member or film arrays here.
    /// In particular this also runs while the modal collection is gone.
    func retireProfile() {
        perspectives.reset()
        discardRecommendationPresentation()
        clubMode = .standard
        shelfScrollPositionIDs[MovieDiscoveryShelfKind.personalizedRecommendations.rawValue] = nil
    }

    private func discardRecommendationPresentation() {
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        discoveryBinding?.forgetPreparedRead()
        club.discardPresentation()
        discoveryWaiters[kind] = nil
        // Keep the five independent rows in the scroll view while the new
        // plan is built. Only a read with the new generation can publish.
        pendingFilterKey = discoveryRead?.key ?? pendingFilterKey
        currentDiscoveryInput = currentDiscoveryInput?.removingSeedTitles()
        discoveryRead = nil
        if discoveryStates[kind] != nil {
            discoveryStates[kind] = MovieDiscoveryShelfState(kind: kind, subtitle: nil)
        }
    }

    func updateShelfAnchor(_ anchor: Int?, for kind: MovieDiscoveryShelfKind,
                           cards: MovieSearchClubCards?, context: MovieSearchActionContext) {
        guard isCurrent(context: context.writeContext) else { return }
        if kind == .personalizedRecommendations {
            guard let cards, cards == clubCards, discoveryBinding?.collection?.isCurrent(context) == true,
                  let row = discoveryRows.first(where: { $0.kind == kind }), let value = row.value,
                  let anchor, value.shelf.results.contains(where: { $0.id == anchor }) else { return }
        } else if anchor == nil, let saved = shelfScrollPositionIDs[kind.rawValue],
                  discoveryStates[kind]?.value?.shelf.results.contains(where: { $0.id == saved }) == true {
            // A lazy row going off screen can temporarily lose its scroll
            // target. Its last visible film still belongs to this shelf.
            return
        }
        if shelfScrollPositionIDs[kind.rawValue] != anchor {
            shelfScrollPositionIDs[kind.rawValue] = anchor
        }
    }
}
