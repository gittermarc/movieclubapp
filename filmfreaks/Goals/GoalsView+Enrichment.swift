// Optional metadata enrichment for goal matching (directors/genres/keywords).

internal import SwiftUI

extension GoalsView {
    private func needsDetailsEnrichment(for types: Set<ViewingCustomGoalType>) -> [Movie] {
        moviesInSelectedYear.filter { movie in
            guard movie.tmdbId != nil else { return false }
            if types.contains(.director), (movie.directors ?? []).isEmpty { return true }
            if types.contains(.genre), (movie.genreIds ?? []).isEmpty,
               (movie.genres ?? []).isEmpty { return true }
            if types.contains(.keyword), (movie.keywordIds ?? []).isEmpty,
               (movie.keywords ?? []).isEmpty { return true }
            return false
        }
    }

    func triggerMetadataEnrichmentIfNeeded() async {
        let context = movieStore.ratingWriteContext
        guard goalsStore.isCurrent(context) else { return }
        let types = Set(customGoalsForSelectedYear.map(\.type))
            .intersection([.director, .genre, .keyword])
        guard !types.isEmpty else { return }
        let targets = needsDetailsEnrichment(for: types)
        guard !targets.isEmpty else { return }

        // The store owns the finite follow-up across windows. A year/goal change
        // can contribute one merged pending snapshot instead of being dropped
        // by a view-local running flag. Movie publications are not triggers.
        await movieStore.enrichGoalsMetadata(targets: targets, types: types) {
            goalsStore.isCurrent(context)
        }
    }
}
