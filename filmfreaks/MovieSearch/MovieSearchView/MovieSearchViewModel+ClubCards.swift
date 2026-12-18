import Foundation

extension MovieSearchViewModel {
    var clubCards: MovieSearchClubCards? {
        guard let binding = discoveryBinding else { return nil }
        if let read = discoveryRead {
            guard binding.permitsControls(read) else { return nil }
        } else {
            guard let key = pendingFilterKey, binding.filtersAreCurrent(key) else { return nil }
        }
        let feedback = discoveryFeedback
        return MovieSearchClubCards(publication: club.displayed?.job.publication,
            plan: discoveryRead?.request.seedPlan ?? .empty, mode: clubMode,
            perspective: perspective, generation: perspectives.actions,
            personalIssue: discoveryRead?.personalIssue, feedbackRevision: feedback.revision,
            awaitingFeedback: !feedback.isReady)
    }

    /// The two selections live on the same bounded, already-scored value.
    /// Keep a surviving anchor even if the corresponding index has changed.
    func toggleClubMode(from previous: MovieRecommendationMode, context: MovieSearchActionContext) {
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        guard previous == clubMode, acceptsVisibleDiscovery,
              discoveryBinding?.collection?.isCurrent(context) == true,
              let row = discoveryRows.first(where: { $0.kind == kind }) else { return }
        let next: MovieRecommendationMode = previous == .standard ? .explore : .standard
        if let anchor = shelfScrollPositionIDs[kind.rawValue], let value = row.value,
           let canonical = discoveryStates[kind]?.value {
            let updated = canonical.presenting(next).shelf.results
            if !updated.contains(where: { $0.id == anchor }) {
                let position = value.shelf.results.firstIndex { $0.id == anchor } ?? 0
                shelfScrollPositionIDs[kind.rawValue] = updated.indices.contains(position)
                    ? updated[position].id : updated.first?.id
            }
        }
        perspectives.renewActions()
        clubMode = next
    }

    /// Once the sheet has opened, it can cover the search surface. Check
    /// the live publication and its deadline without depending on focus.
    func detailValidity(for item: MovieSearchDiscoveryItem, context: MovieSearchActionContext)
        -> (@MainActor () -> Bool)? {
        guard item.kind == .personalizedRecommendations else { return nil }
        guard let source = item.club, source == clubCards,
              discoveryRows.contains(where: {
                  $0.kind == item.kind && $0.shelf.results.contains(item.result)
              }) else { return { false } }
        let generation = source.generation
        let publication = source.publication
        let result = item.result
        return { [weak self] in
            guard let self, self.discoveryBinding?.collection?.isCurrent(context) == true,
                  let active = self.clubCards, active.generation == generation,
                  active.publication == publication, active.personalIssue == nil,
                  let job = self.club.displayed?.job, job.key == self.discoveryRead?.key,
                  job.neutral.isUsable(at: self.dependencies.now()) else { return false }
            // A detail host can itself hide a related title. The original film
            // may move beyond the limit without losing its public source.
            let feedback = self.discoveryFeedback
            return feedback.isReady && feedback.context == job.feedback.context
                && !feedback.hiddenIDs.contains(result.id)
        }
    }

    func acceptsCard(_ item: MovieSearchDiscoveryItem, action: MovieSearchDiscoveryAction,
                     context: MovieSearchActionContext) -> Bool {
        guard acceptsVisibleDiscovery, let collection = discoveryBinding?.collection,
              collection.isCurrent(context), isCurrent(context: context.writeContext),
              let row = discoveryRows.first(where: { $0.kind == item.kind }),
              row.shelf.kind == item.kind, row.shelf.results.contains(item.result) else { return false }
        if item.kind == .personalizedRecommendations {
            guard let source = item.club, source == clubCards else { return false }
            if action == .hide, !discoveryFeedback.canHide || item.result.id <= 0 { return false }
        } else if action == .similar || action == .hide {
            return false
        }
        return !collection.watched.contains { MovieDiscoveryMembershipResolver.matches(item.result, movie: $0) }
            && !collection.backlog.contains { MovieDiscoveryMembershipResolver.matches(item.result, movie: $0) }
    }
}
