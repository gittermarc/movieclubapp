#if DEBUG
import Foundation

/// The PR01 history is checked against the unit fixture. The real shell still owns
/// its session and group binding. One opt-in credit holds the dashboard pipeline.
@MainActor
struct AppShellUITestYearInReview: RatingSyncTiming {
    private static let cutoff = instant("2026-09-30T12:00:00Z")
    var now: Date { Self.cutoff }
    var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.locale = Locale(identifier: "de_DE")
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    var clock: YearInReviewClock {
        let instant = now
        let zone = calendar.timeZone
        return YearInReviewClock {
            YearInReviewMoment(now: instant, timeZone: zone, locale: Locale(identifier: "de_DE"))
        }
    }

    func makeClubModel() -> ClubHomeModel {
        let instant = now
        let local = calendar
        return ClubHomeModel(now: { instant }, calendar: { local }, timeZone: { local.timeZone },
                             sleep: { _ in throw CancellationError() })
    }

    func sleep(for seconds: TimeInterval) async throws { throw CancellationError() }

    static func movies(groupID: String, holdPeople: Bool) -> [Movie] {
        watched.map { film in
            var entered = film
            entered.groupId = groupID
            if holdPeople, film.id == id(11) {
                entered.cast = [CastMember(personId: 920_001, name: "Darsteller 001")]
            }
            return entered
        }
    }

    static let a = User(id: id(1), name: "A")
    static let b = User(id: id(2), name: "B")
    static let c = User(id: id(3), name: "C")
    static let members = [a, b, c]

    static func id(_ key: UInt8) -> UUID {
        UUID(uuid: (0x59, 0x45, 0x41, 0x52, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, key))
    }

    private static func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }

    static func row(
        _ key: UInt8, _ member: User, _ score: Int?,
        criteria: [RatingCriterion: Int] = [:], comment: String? = nil, updated: Date? = nil
    ) -> Rating {
        Rating(id: id(key), reviewerId: member.id, reviewerName: member.name,
               scores: criteria, comment: comment, fazitScore: score, updatedAt: updated)
    }

    private static func film(
        _ key: UInt8, _ title: String, _ date: Date?, _ rows: [Rating] = [], genre: String? = nil
    ) -> Movie {
        Movie(id: id(key), title: title, year: "1998", ratings: rows,
              watchedDate: date, genres: genre.map { [$0] })
    }

    private static let watched: [Movie] = [
        film(11, "Brücke", instant("2026-01-17T12:00:00Z"), [
            row(51, a, 8), row(52, b, nil, criteria: [.action: 3, .music: 3]),
            row(53, c, nil, comment: "Nur Text")
        ], genre: "Thriller"),
        film(12, "Hafen", instant("2026-03-02T12:00:00Z"), [
            row(54, a, 6), row(55, b, 8), row(56, c, 10)
        ], genre: "Thriller"),
        film(13, "Flut", instant("2026-03-09T12:00:00Z"), [
            row(57, a, 9), row(58, b, 9), row(59, c, 9)
        ], genre: "Drama"),
        film(14, "Nebel", instant("2026-03-20T12:00:00Z"), [
            row(60, a, 9, updated: instant("2026-03-20T20:00:00Z")),
            row(61, a, nil, comment: "Noch einmal sehen", updated: instant("2026-03-21T10:00:00Z"))
        ], genre: "Thriller"),
        film(15, "Licht", instant("2026-08-03T12:00:00Z")),
        film(16, "Ohne Datum", nil, [row(62, b, 4, updated: cutoff)]),
        film(21, "Deich", instant("2025-02-01T12:00:00Z"), [row(63, a, 6), row(64, b, 8)]),
        film(22, "Sand", instant("2025-05-01T12:00:00Z"), [row(65, a, 7), row(66, b, 7)]),
        film(23, "Strand", instant("2025-09-30T23:59:59Z"), [row(67, a, 8), row(68, b, 6)]),
        film(24, "Eis", instant("2025-12-31T12:00:00Z"), [
            row(69, a, 5, updated: instant("2026-01-02T12:00:00Z"))
        ])
    ]
}
#endif
