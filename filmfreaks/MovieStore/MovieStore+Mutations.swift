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

}
