//
//  GoalsView+Enrichment.swift
//  filmfreaks
//
//  Optional metadata enrichment for goal matching (directors/genres/keywords).
//

internal import SwiftUI

extension GoalsView {

    // MARK: - Metadata Enrichment (nur wenn nötig)

    private func needsDetailsEnrichment(for goalTypes: Set<ViewingCustomGoalType>) -> [Movie] {
        return moviesInSelectedYear.filter { m in
            guard m.tmdbId != nil else { return false }
            if goalTypes.contains(.director) {
                if (m.directors ?? []).isEmpty { return true }
            }
            if goalTypes.contains(.genre) {
                if (m.genreIds ?? []).isEmpty && (m.genres ?? []).isEmpty { return true }
            }
            if goalTypes.contains(.keyword) {
                if (m.keywordIds ?? []).isEmpty && (m.keywords ?? []).isEmpty { return true }
            }
            return false
        }
    }

    func triggerMetadataEnrichmentIfNeeded() async {
        let context = movieStore.ratingWriteContext
        guard goalsStore.isCurrent(context), enrichmentContext != context else { return }

        let typesNeeded = Set(customGoalsForSelectedYear.map { $0.type })
            .intersection([.director, .genre, .keyword])

        guard !typesNeeded.isEmpty else { return }

        let targets = needsDetailsEnrichment(for: typesNeeded)
        guard !targets.isEmpty else { return }

        enrichmentContext = context
        defer {
            if enrichmentContext == context { enrichmentContext = nil }
        }

        // Wir holen pro Film einmal "große" Details (credits+keywords+genres),
        // weil wir damit alle Goal-Typen in einem Request abdecken.
        struct Update {
            let sourceMovie: Movie
            let patch: MovieMetadataLoadedMoviePatch
            let popularitySeeds: [PersonPopularityStore.Seed]
        }

        var updates: [Update] = []
        updates.reserveCapacity(targets.count)

        await withTaskGroup(of: Update?.self) { group in
            for m in targets {
                guard let tmdbId = m.tmdbId else { continue }

                group.addTask {
                    do {
                        let details = try await TMDbAPI.shared.fetchMovieDetails(id: tmdbId)

                        let seeds: [PersonPopularityStore.Seed] = {
                            guard let credits = details.credits else { return [] }
                            var out: [PersonPopularityStore.Seed] = []
                            out.reserveCapacity(credits.cast.count + credits.crew.count)

                            for c in credits.cast {
                                guard let pop = c.popularity else { continue }
                                out.append(PersonPopularityStore.Seed(personId: c.id, popularity: pop))
                            }
                            for c in credits.crew {
                                guard let pop = c.popularity else { continue }
                                out.append(PersonPopularityStore.Seed(personId: c.id, popularity: pop))
                            }
                            return out
                        }()

                        return Update(
                            sourceMovie: m,
                            patch: MovieMetadataLoadedMoviePatch(details: details),
                            popularitySeeds: seeds
                        )
                    } catch {
                        return nil
                    }
                }
            }

            for await u in group {
                if let u { updates.append(u) }
            }
        }

        guard !updates.isEmpty, context == movieStore.ratingWriteContext,
              goalsStore.isCurrent(context), !Task.isCancelled else { return }

        // ✅ Seed Popularity aus Details-Credits (ohne /person Calls)
        let allSeeds: [PersonPopularityStore.Seed] = updates.flatMap { $0.popularitySeeds }
        PersonPopularityStore.shared.ingestPopularity(seeds: allSeeds)

        GoalsMetadataEnrichment.apply(
            updates.map { GoalsMetadataEnrichment.Update(sourceMovie: $0.sourceMovie, patch: $0.patch) },
            types: typesNeeded, context: context, movieStore: movieStore
        )
    }
}
