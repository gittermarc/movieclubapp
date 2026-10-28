//
//  MovieStore+Mutations.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

import Foundation

internal extension MovieStore {

    // MARK: - Ratings (Version B: MovieRating Records)

    /// Ratings belong to watched movies only. Keeping this rule in the store
    /// prevents stale sheets or secondary entry points from writing backlog ratings.
    func ratingEligibility(for movieId: UUID) -> MovieRatingEligibility {
        MovieRatingEligibility.evaluate(
            movieID: movieId,
            watchedMovies: movies,
            backlogMovies: backlogMovies
        )
    }

    /// Stable reviewer identity key used to merge ratings.
    func reviewerKey(_ r: Rating) -> String {
        if let rid = r.reviewerId { return rid.uuidString.lowercased() }
        if let gid = currentGroupId, !gid.isEmpty {
            return StableID.deterministicUUID(forName: r.reviewerName, groupId: gid).uuidString.lowercased()
        }
        return r.reviewerName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// Ensures reviewerId is present for legacy ratings (best-effort).
    func normalizedRating(_ r: Rating) -> Rating {
        var copy = r
        if copy.reviewerId == nil, let gid = currentGroupId, !gid.isEmpty {
            copy.reviewerId = StableID.deterministicUUID(forName: copy.reviewerName, groupId: gid)
        }
        return copy
    }

    /// Merged Ratings: `incoming` überschreibt bestehende Ratings pro Reviewer (stabile IDs).
    func mergeRatings(existing: [Rating], incoming: [Rating]) -> [Rating] {
        var out = existing.map(normalizedRating)
        for raw in incoming {
            let r = normalizedRating(raw)
            let key = reviewerKey(r)
            if let idx = out.firstIndex(where: { reviewerKey($0) == key }) {
                out[idx] = r
            } else {
                out.append(r)
            }
        }
        return out
    }

    @discardableResult
    func applyLoadedMoviePatch(
        _ patch: MovieMetadataLoadedMoviePatch,
        toMovieId movieId: UUID,
        isBacklog: Bool
    ) -> Bool {
        if isBacklog {
            var backlog = backlogMovies
            guard let index = backlog.firstIndex(where: { $0.id == movieId }) else {
                return false
            }

            let originalMovie = backlog[index]
            let updatedMovie = patch.applied(to: originalMovie)
            guard updatedMovie != originalMovie else {
                return true
            }

            backlog[index] = updatedMovie
            backlogMovies = backlog
            return true
        }

        var watched = movies
        guard let index = watched.firstIndex(where: { $0.id == movieId }) else {
            return false
        }

        let originalMovie = watched[index]
        let updatedMovie = patch.applied(to: originalMovie)
        guard updatedMovie != originalMovie else {
            return true
        }

        watched[index] = updatedMovie
        movies = watched
        return true
    }

    // MARK: - ✅ CAST Migration (Legacy → TMDb Person IDs)

    func migrateCastDataIfNeeded() async {
        if isMigratingCast { return }
        isMigratingCast = true
        defer { isMigratingCast = false }

        // Snapshot
        let context = ratingWriteContext
        let runtimeID = cloudRefreshRuntimeID
        let watchedSnapshot = self.movies
        let backlogSnapshot = self.backlogMovies

        func needsMigration(_ movie: Movie) -> Bool {
            guard let cast = movie.cast, !cast.isEmpty else { return movie.tmdbId != nil }
            // Legacy IDs sind negativ (aus dem Decoder)
            return cast.contains(where: { $0.personId < 0 }) && movie.tmdbId != nil
        }

        let watchedTargets = watchedSnapshot.filter(needsMigration)
        let backlogTargets = backlogSnapshot.filter(needsMigration)

        if watchedTargets.isEmpty && backlogTargets.isEmpty { return }

        struct Update {
            let movieId: UUID
            let isBacklog: Bool
            let newCast: [CastMember]
            let popularitySeeds: [PersonPopularityStore.Seed]
        }

        var updates: [Update] = []
        updates.reserveCapacity(watchedTargets.count + backlogTargets.count)

        // Wir ziehen IDs + tmdbId raus, damit wir sauber parallelisieren können
        let watchedJobs: [(UUID, Int)] = watchedTargets.compactMap { m in
            guard let tmdb = m.tmdbId else { return nil }
            return (m.id, tmdb)
        }
        let backlogJobs: [(UUID, Int)] = backlogTargets.compactMap { m in
            guard let tmdb = m.tmdbId else { return nil }
            return (m.id, tmdb)
        }

        // Parallel, aber mit überschaubarer Last
        await withTaskGroup(of: Update?.self) { group in
            for (movieId, tmdbId) in watchedJobs {
                group.addTask {
                    do {
                        let credits = try await TMDbAPI.shared.fetchMovieCredits(id: tmdbId)

                        let seeds: [PersonPopularityStore.Seed] = {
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

                        let cast = credits.cast
                            .prefix(30)
                            .map { CastMember(personId: $0.id, name: $0.name) }
                        return Update(movieId: movieId, isBacklog: false, newCast: cast, popularitySeeds: seeds)
                    } catch {
                        return nil
                    }
                }
            }

            for (movieId, tmdbId) in backlogJobs {
                group.addTask {
                    do {
                        let credits = try await TMDbAPI.shared.fetchMovieCredits(id: tmdbId)

                        let seeds: [PersonPopularityStore.Seed] = {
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

                        let cast = credits.cast
                            .prefix(30)
                            .map { CastMember(personId: $0.id, name: $0.name) }
                        return Update(movieId: movieId, isBacklog: true, newCast: cast, popularitySeeds: seeds)
                    } catch {
                        return nil
                    }
                }
            }

            for await u in group {
                guard context == ratingWriteContext, runtimeID == cloudRefreshRuntimeID,
                      !Task.isCancelled else {
                    group.cancelAll()
                    return
                }
                if let u { updates.append(u) }
            }
        }

        guard !updates.isEmpty, context == ratingWriteContext,
              runtimeID == cloudRefreshRuntimeID, !Task.isCancelled else { return }

        // ✅ Seed popularity aus Credits (ohne /person Calls)
        let allSeeds: [PersonPopularityStore.Seed] = updates.flatMap { $0.popularitySeeds }
        PersonPopularityStore.shared.ingestPopularity(seeds: allSeeds)

        // Apply only cast fields to the latest models, preserving edits made during the fetch.
        var watched = self.movies
        var backlog = self.backlogMovies
        for u in updates {
            if u.isBacklog {
                if let idx = backlog.firstIndex(where: { $0.id == u.movieId }) {
                    backlog[idx].cast = u.newCast
                }
            } else {
                if let idx = watched.firstIndex(where: { $0.id == u.movieId }) {
                    watched[idx].cast = u.newCast
                }
            }
        }

        // ✅ Set nur einmal (spart Persistenz-/Cloud-Overhead)
        self.movies = watched
        self.backlogMovies = backlog
    }
}
