#if DEBUG
import Foundation

extension PerformanceCollection {
    static let members = (0..<6).map { index in
        User(id: identifier(0x41, index), name: "Testprofil \(index + 1)")
    }
    static let posterPaths = (0..<16).map { "/pr4-\($0).jpg" }
    // 18 October 2030, 11:00 UTC, one hour before the fixture's Club clock.
    static let latestViewing = Date(timeIntervalSince1970: 1_918_551_600)

    /// One-based sequence in the last two bytes. Independent of hash seeds and locale.
    private nonisolated static func identifier(_ space: UInt8, _ index: Int) -> UUID {
        let value = UInt32(index + 1)
        return UUID(uuid: (space, 0, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0,
                           UInt8(value >> 8), UInt8(truncatingIfNeeded: value)))
    }

    static func movieID(_ index: Int) -> UUID { identifier(0x40, index) }

    private static let genres = ["Drama", "Komödie", "Abenteuer", "Thriller", "Animation", "Musik"]
    private static let locations = ["Kino", "Zuhause", "Freilichtbühne"]
    private static let castPool = (0..<120).map {
        CastMember(personId: 8_300_000 + $0, name: "Ensemble \($0 + 1)")
    }

    static func movies(indices: Range<Int>, groupID: String, watched: Bool) -> [Movie] {
        indices.map { index in
            let contributor = members[index % members.count]
            let date = latestViewing.addingTimeInterval(-Double(index) * 86_400)
            let first = index % genres.count
            let second = (first + 1) % genres.count
            let title = index.isMultiple(of: 5)
                ? "Film \(index + 1) – Die letzte Vorstellung hinter den sieben Hügeln am anderen Ende der Stadt"
                : "Film \(index + 1) – Kinotage"
            var cast = (0..<4).map { castPool[(index + 29 * $0) % castPool.count] }
            // Legacy cast IDs in the backlog exercise the real optional startup
            // queue without changing the watched movies used by StatsView.
            if !watched && index.isMultiple(of: 5) {
                cast[0] = CastMember(personId: -1, name: cast[0].name)
            }
            var movie = Movie(id: movieID(index), title: title, year: String(1980 + index % 37),
                tmdbRating: Double(40 + index % 56) / 10,
                ratings: watched ? contributions(index, date: date) : [],
                posterPath: posterPaths[index % posterPaths.count],
                watchedDate: watched && index % 5 != 4 ? date : nil,
                watchedLocation: watched ? locations[index % locations.count] : nil,
                tmdbId: 8_100_000 + index, genres: [genres[first], genres[second]],
                genreIds: [9_100 + first, 9_100 + second], suggestedBy: contributor.name, cast: cast,
                directors: [CastMember(personId: 8_400_000 + first, name: "Regie \(first + 1)")],
                addedAt: date.addingTimeInterval(-172_800), addedById: contributor.id, addedByName: contributor.name)
            movie.groupId = groupID
            return movie
        }
    }

    private static func contributions(_ index: Int, date: Date) -> [Rating] {
        // Include missing contributions, fully reviewed movies and text-only entries.
        let count = index % (members.count + 1)
        return (0..<count).map { offset in
            let member = members[(index + offset) % members.count]
            let textOnly = offset == 0 && !index.isMultiple(of: 3)
            let scores: [RatingCriterion: Int] = textOnly ? [:] : [
                .action: 1 + index % 3, .music: 1 + offset % 3,
                .suspense: 1 + (index + offset) % 3
            ]
            return Rating(id: identifier(0x42, index * members.count + offset),
                reviewerId: member.id, reviewerName: member.name, scores: scores,
                comment: textOnly ? "Die letzte Szene von Film \(index + 1) bleibt mir in Erinnerung." : nil,
                fazitScore: textOnly ? nil : 1 + (index + offset) % 10,
                updatedAt: date.addingTimeInterval(Double(offset + 1) * 60))
        }
    }
}
#endif
