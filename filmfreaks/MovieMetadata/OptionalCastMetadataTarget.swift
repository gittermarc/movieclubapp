import Foundation

@MainActor
struct OptionalCastMetadataTarget {
    let source: Movie
    let isBacklog: Bool
    let sourceID: UUID
    let castID: UUID

    var request: OptionalMovieMetadataService.Request {
        .init(key: .credits(source.tmdbId ?? 0), sourceID: sourceID)
    }

    static func snapshot(store: MovieStore) -> [Self] {
        func targets(_ list: [Movie], isBacklog: Bool) -> [Self] {
            list.compactMap { movie in
                guard let tmdbID = movie.tmdbId, tmdbID > 0,
                      movie.cast?.isEmpty != false || movie.cast?.contains(where: { $0.personId < 0 }) == true,
                      let castID = store.optionalMetadataSources.castID(movieID: movie.id, isBacklog: isBacklog)
                else { return nil }
                return Self(source: movie, isBacklog: isBacklog,
                            sourceID: store.optionalMetadataSourceID(movieID: movie.id, isBacklog: isBacklog),
                            castID: castID)
            }
        }
        return targets(store.movies, isBacklog: false) + targets(store.backlogMovies, isBacklog: true)
    }

    func isCurrent(store: MovieStore) -> Bool {
        guard store.optionalMetadataTargetIsCurrent(source: source, isBacklog: isBacklog, sourceID: sourceID),
              store.optionalMetadataSources.castID(movieID: source.id, isBacklog: isBacklog) == castID else { return false }
        let list = isBacklog ? store.backlogMovies : store.movies
        return list.first(where: { $0.id == source.id })?.cast == source.cast
    }
}
