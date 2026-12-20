#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Do not rebuild watched rows from a review index. The stable IDs belong to the fixture only.
enum CollectionExportHistory {
    private typealias Club = YearInReviewHistory
    static let watched = Club.watched
    static let members = Club.members
    static let now = Club.now
    static let former = User(id: Club.id(6), name: "Ehemalig")
    static let backlog = [
        Club.film(31, "Matinee", nil),
        Club.film(32, "Nachspiel", nil, [
            Club.row(71, former, 7, comment: "Früher gesehen", updated: Club.instant("2024-12-01T12:00:00Z"))
        ])
    ]

    static var foreign: Movie {
        var film = Club.film(33, "Andere Gruppe", nil)
        film.groupId = "outside"
        return film
    }

    static var duplicate: Movie {
        Club.film(11, "Weitere Kopie", nil)
    }
}
#endif
