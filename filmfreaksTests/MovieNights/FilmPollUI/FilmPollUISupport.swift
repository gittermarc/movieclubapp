import Foundation
@testable import filmfreaks

@MainActor
enum FilmPollUISupport {
    static func addSecondMovie(_ f: CompletionWorkflowFixture) {
        var second = Movie(title: "Zweiter zulässiger Film", year: "2025")
        second.groupId = f.group
        f.movies.backlogMovies = [f.backlog, second]
    }

    static func prepare(_ model: MovieNightFilmPollCreateModel, _ f: CompletionWorkflowFixture) {
        model.confirmTarget()
        model.edit {
            $0.selectedMovieIDs = f.movies.backlogMovies.map(\.id)
            $0.confirmsCandidates = true
        }
    }

    static func creation(_ f: CompletionWorkflowFixture, eventID: UUID? = nil,
                         presetID: UUID? = nil, timeZone: TimeZone = .current) -> MovieNightFilmPollCreateModel {
        MovieNightFilmPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
            movies: f.movies, users: f.users, eventID: eventID, presetID: presetID,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now }, timeZone: timeZone,
            perform: { command, authority in
                await f.nights.performPoll(command, authority: authority, now: PollTestSupport.now)
            })
    }

    static func ballot(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture,
                       nights: MovieNightStore? = nil) -> MovieNightFilmPollBallotModel {
        let store = nights ?? f.nights!
        return MovieNightFilmPollBallotModel(poll: poll, authority: f.planningAuthority(nights: store),
            makeAuthority: { f.planningAuthority(nights: store) }, nights: store, users: f.users,
            movies: f.movies, now: { PollTestSupport.now })
    }
}
