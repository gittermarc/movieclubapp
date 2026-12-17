//
//  MovieDiscoveryMembershipResolver.swift
//  filmfreaks
//

import Foundation

nonisolated enum MovieDiscoveryMembershipResolver {
    static func isKnown(
        _ result: TMDbMovieResult,
        watched: [Movie],
        backlog: [Movie],
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>
    ) -> Bool {
        let resultKey = MovieSearchMapper.key(for: result)
        if localWatchedKeys.contains(resultKey) || localBacklogKeys.contains(resultKey) {
            return true
        }

        if watched.contains(where: { matches(result, movie: $0) }) { return true }
        if backlog.contains(where: { matches(result, movie: $0) }) { return true }
        return false
    }

    static func matches(_ result: TMDbMovieResult, movie: Movie) -> Bool {
        if let tmdbId = movie.tmdbId, tmdbId == result.id {
            return true
        }
        return MovieSearchMapper.key(for: result) == MovieSearchMapper.key(for: movie)
    }
}

/// One local snapshot for the whole candidate pool. As in matches(_:movie:),
/// a different positive TMDb ID does not rule out a title/year match.
nonisolated struct MovieDiscoveryMembershipIndex: Sendable {
    private let ids: Set<Int>
    private let keys: Set<String>

    init(_ request: MovieDiscoveryRequest, currentMovie: Movie? = nil) {
        var ids = Set<Int>()
        var keys = request.localWatchedKeys.union(request.localBacklogKeys)
        func include(_ movie: Movie) {
            if let id = movie.tmdbId { ids.insert(id) }
            keys.insert(MovieSearchMapper.key(for: movie))
        }
        request.existingWatched.forEach(include)
        request.existingBacklog.forEach(include)
        if let currentMovie { include(currentMovie) }
        self.ids = ids
        self.keys = keys
    }

    func isKnown(_ result: TMDbMovieResult) -> Bool {
        ids.contains(result.id) || keys.contains(MovieSearchMapper.key(for: result))
    }

    func isKnown(_ variant: MovieDiscoveryTitleVariant) -> Bool {
        keys.contains(variant.key)
    }
}
