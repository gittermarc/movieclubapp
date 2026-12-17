import Foundation

extension MovieSearchViewModel {
    var clubCards: MovieSearchClubCards? {
        guard let read = discoveryRead else { return nil }
        return MovieSearchClubCards(publication: club.displayed?.job.id,
                                    plan: read.request.seedPlan, mode: clubMode)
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
        clubMode = next
    }

    func acceptsCard(_ item: MovieSearchDiscoveryItem, action: MovieSearchDiscoveryAction,
                     context: MovieSearchActionContext) -> Bool {
        guard acceptsVisibleDiscovery, let collection = discoveryBinding?.collection,
              collection.isCurrent(context), isCurrent(context: context.writeContext),
              let row = discoveryRows.first(where: { $0.kind == item.kind }),
              row.shelf.kind == item.kind, row.shelf.results.contains(item.result) else { return false }
        if item.kind == .personalizedRecommendations {
            guard let source = item.club, source == clubCards else { return false }
        } else if action == .similar {
            return false
        }
        return !collection.watched.contains { MovieDiscoveryMembershipResolver.matches(item.result, movie: $0) }
            && !collection.backlog.contains { MovieDiscoveryMembershipResolver.matches(item.result, movie: $0) }
    }
}
