import Foundation
@testable import filmfreaks

/// Stable continuation of the PR01 club history for ranking and presentation.
/// The three public pages contain four films, six independent origins and two repeats.
enum MovieDiscoveryOriginFixture {
    static let now = MovieTasteClubFixture.date
    static let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    static func request(backlog: [Movie] = [], limit: Int = 12) -> MovieDiscoveryRequest {
        let watched = MovieTasteClubFixture.history.prefix(3).enumerated().map { index, film in
            var seed = film
            seed.watchedDate = now.addingTimeInterval(-Double(index) * 86_400)
            return seed
        }
        return MovieDiscoveryRequest(
            existingWatched: watched, existingBacklog: backlog,
            localWatchedKeys: Set(watched.map { MovieSearchMapper.key(for: $0) }),
            localBacklogKeys: Set(backlog.map { MovieSearchMapper.key(for: $0) }),
            regionCode: "DE", limitPerShelf: limit
        )
    }

    static func hits(for seed: Int) -> [TMDbMovieResult] {
        switch seed {
        case 11: return [hit(201, genres: [28, 12]), hit(202, genres: [18]),
                         hit(201, genres: [28, 12], poster: "/repeat.jpg")]
        case 12: return [hit(203), hit(201, genres: [28, 12], poster: "/other.jpg"), hit(203)]
        case 13: return [hit(204, genres: [35]), hit(202, genres: [18])]
        default: return []
        }
    }

    static func hit(_ id: Int, genres: [Int]? = nil, poster: String? = nil) -> TMDbMovieResult {
        TMDbMovieResult(id: id, title: "Kandidat \(id)", release_date: "2023-01-02",
                        vote_average: 6.0, poster_path: poster, genre_ids: genres)
    }

    static let origins: [MovieDiscoveryOrigin] = [
        .init(movieID: 201, seedID: 11, source: .recommendations, position: 1),
        .init(movieID: 202, seedID: 11, source: .recommendations, position: 2),
        .init(movieID: 203, seedID: 12, source: .recommendations, position: 1),
        .init(movieID: 201, seedID: 12, source: .recommendations, position: 2),
        .init(movieID: 204, seedID: 13, source: .recommendations, position: 1),
        .init(movieID: 202, seedID: 13, source: .recommendations, position: 2)
    ]
}
