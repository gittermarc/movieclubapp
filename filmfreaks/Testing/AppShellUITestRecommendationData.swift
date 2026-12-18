#if DEBUG
import Foundation

/// Public responses and the independent local history of the opt-in search fixture.
nonisolated enum AppShellUITestRecommendationData {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    @MainActor static func movies(groupID: String) -> [Movie] {
        let members = AppShellUITestFixture.members
        let area: UInt8 = groupID == AppShellUITestFixture.groupA ? 1 : 2
        let titles = ["Nachtzug", "Küstenlicht", "Morgenrot"]
        // In the perspective scenario the two members disagree. The first
        // member's only strong starting point is Küstenlicht. Both see
        // Morgenrot as a recent film, but neither assigned it a number.
        let usual: [Int?] = [9, 5, nil]
        let selected: [Int?] = AppShellUITestConfiguration.personalRecommendations ? [5, 9, nil] : usual
        let genres = [28, 18, 35]
        return titles.indices.map { index in
            let date = now.addingTimeInterval(-Double((index + 1) * 86_400))
            let ratings = members.enumerated().map { position, member in
                let score = (position == 0 ? selected : usual)[index]
                return Rating(id: key(area, UInt8(index * 10 + position + 1)), reviewerId: member.id,
                              reviewerName: member.name, scores: [:],
                              comment: score == nil ? "Gesehen im Club." : nil,
                              fazitScore: score, updatedAt: date)
            }
            var movie = Movie(id: key(area, UInt8(index + 50)), title: titles[index], year: "2025",
                ratings: ratings, watchedDate: date, tmdbId: 950_001 + index, genreIds: [genres[index]])
            movie.groupId = groupID
            return movie
        }
    }

    private static func key(_ group: UInt8, _ item: UInt8) -> UUID {
        UUID(uuid: (0x50, 0x52, 0x30, 0x35, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, group, item))
    }

    static func recommendations(seed: Int, page: Int) throws -> TMDbSearchResponse {
        guard page == 1 else { throw TMDbError.requestFailed }
        switch seed {
        case 950_001: return response(([951_001, 951_002] + Array(951_004..<951_014)).map(hit))
        case 950_002: return response([hit(951_003)])
        case 950_003: return response([hit(951_001)])
        default: throw TMDbError.requestFailed
        }
    }

    static func response(_ hits: [TMDbMovieResult]) -> TMDbSearchResponse {
        TMDbSearchResponse(page: 1, results: hits, total_pages: 1, total_results: hits.count)
    }

    static func hit(_ id: Int) -> TMDbMovieResult {
        let title: String
        switch id {
        case 951_001: title = "Blaue Stunde"
        case 951_002: title = "Winter am Fluss"
        case 951_003: title = "Kleine Umwege"
        case 952_001: title = "Am anderen Ufer"
        default: title = "Lichtspiel \(id - 951_000)"
        }
        return TMDbMovieResult(id: id, title: title, release_date: "2026-03-01", vote_average: 7.4,
            poster_path: "/club-\(id).png", genre_ids: [id == 951_003 ? 18 : 28])
    }

    static func details(_ id: Int) -> TMDbMovieDetails {
        let item = hit(id)
        let genre = id == 951_003 ? TMDbGenre(id: 18, name: "Drama") : TMDbGenre(id: 28, name: "Action")
        return TMDbMovieDetails(id: id, title: item.title, tagline: "Eine Reise beginnt.",
            overview: String(repeating: "Kurz vor der Abfahrt entdeckt Ella eine Nachricht am Bahnsteig. ", count: 15),
            release_date: item.release_date, runtime: 123, vote_average: 7.4,
            poster_path: item.poster_path, genres: [genre])
    }
}
#endif
