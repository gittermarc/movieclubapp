import Foundation
@testable import filmfreaks

nonisolated enum FilmPollModelSupport {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let creator = PollTestSupport.creator
    static let member = PollTestSupport.member
    static let groupID = "film-poll-models"

    static func movie(title: String = "Film", groupID: String? = FilmPollModelSupport.groupID) -> Movie {
        var movie = Movie(title: title, year: "2026")
        movie.groupId = groupID
        return movie
    }

    static func event() -> MovieNightEvent {
        MovieNightEvent(groupId: groupID, proposedStart: now.addingTimeInterval(3600),
            createdAt: now, updatedAt: now, proposerUserId: creator, proposerName: "Ersteller")
    }

    static func poll(movies: [Movie]? = nil, event: MovieNightEvent? = nil,
                     source: MovieNightFilmPollSource? = nil) throws -> MovieNightPoll {
        let candidates = movies ?? [movie(title: "Eins"), movie(title: "Zwei")]
        let command = try MovieNightPollCommand.createFilmPoll(event: event ?? self.event(), creatorID: creator,
            title: "Welcher Film?", options: candidates.map { .init(movieRef: .init(movie: $0)) }, source: source, now: now)
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        return poll
    }

    static func ballot(poll: MovieNightPoll, memberID: UUID = FilmPollModelSupport.member, favorites: [UUID],
                       baseline: MovieNightPollBallot? = nil) throws -> MovieNightPollBallot {
        let command = try MovieNightPollCommand.approveFilms(poll: poll, baseline: baseline, memberID: memberID,
            favoriteOptionIDs: favorites, now: now)
        guard case .ballot(_, _, let ballot) = command.mutation else { throw MovieNightPollError.unreadable }
        return ballot
    }
}
