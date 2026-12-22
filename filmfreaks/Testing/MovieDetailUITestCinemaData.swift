#if DEBUG
import Foundation

/// Shared, immutable sample for both detail entry points. Nested recommendations
/// receive their own title and cannot recursively generate further suggestions.
nonisolated struct MovieDetailUITestCinemaData: Sendable {
    let artwork: Bool
    var poster: String? { artwork ? "/kino-plakat.png" : nil }
    var backdrop: String? { artwork ? "/kino-hintergrund.png" : nil }

    let summary = TMDbCollectionSummary(id: 920_001, name: "Stadtgeschichten",
                                        poster_path: nil, backdrop_path: nil)
    let recommendations = [
        TMDbMovieResult(id: 920_003, title: "Lichter im Atelier", release_date: "2025-02-14",
                        vote_average: 8.1, poster_path: nil)
    ]

    func collection(id: Int, title: String) -> TMDbCollectionDetails? {
        guard id == summary.id else { return nil }
        return TMDbCollectionDetails(id: id, name: summary.name, parts: [
            TMDbCollectionPart(id: MovieDetailUITestMetadata.movieID, title: title,
                               release_date: "2026-10-17", poster_path: poster, vote_average: 7.8),
            TMDbCollectionPart(id: 920_002, title: "Die zweite Vorstellung", release_date: "2028-04-04")
        ])
    }

    func secondaryDetails(for id: Int) -> TMDbMovieDetails {
        if let movie = recommendations.first(where: { $0.id == id }) {
            return TMDbMovieDetails(id: id, title: movie.title, tagline: "Abendlicht im Atelier",
                release_date: movie.release_date, vote_average: movie.vote_average)
        }
        return TMDbMovieDetails(id: id, title: "Die zweite Vorstellung", vote_average: 0)
    }

    static func person(id: Int) throws -> TMDbPersonDetails {
        guard id == 910_100 else { throw TMDbError.requestFailed }
        return TMDbPersonDetails(id: id, name: "Erste Testperson",
            biography: String(repeating: "Sie rettete verschollenes Filmmaterial aus alten Archiven. ", count: 16),
            birthday: "1980-03-19", deathday: nil, place_of_birth: "München",
            profile_path: "/person.png", homepage: nil, known_for_department: "Acting",
            also_known_as: nil, popularity: nil)
    }
}
#endif
