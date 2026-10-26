import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollModelTests {
    @Test func bothKindsRoundTripWithoutCrossDecodingOrChangingTheCommonEnvelope() throws {
        let film = try FilmPollModelSupport.poll()
        let date = try PollTestSupport.poll()
        for poll in [film, date] {
            let data = try JSONEncoder().encode(poll)
            let copy = try JSONDecoder().decode(MovieNightPoll.self, from: data)
            #expect(copy == poll)
            #expect(copy.schemaVersion == 1)
            try copy.validate()
        }
        #expect(try film.kind() == .film)
        #expect(try date.kind() == .date)
        #expect(throws: MovieNightPollError.self) { _ = try film.dateContent() }
        #expect(throws: MovieNightPollError.self) { _ = try date.filmContent() }
        let favorites = try film.filmContent().options.map(\.id)
        let ballot = try FilmPollModelSupport.ballot(poll: film, favorites: favorites)
        let ballotCopy = try JSONDecoder().decode(MovieNightPollBallot.self, from: JSONEncoder().encode(ballot))
        #expect(ballotCopy == ballot)
        #expect(try ballotCopy.filmContent(for: film).favoriteOptionIDs.count == 2)
        #expect(throws: MovieNightPollError.self) { _ = try ballotCopy.dateContent(for: date) }
    }

    @Test func emptySubmittedAndRevisionedWithdrawalAreDistinctAndRejectOldReplay() throws {
        let poll = try FilmPollModelSupport.poll()
        let empty = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: FilmPollModelSupport.member, favoriteOptionIDs: [], now: FilmPollModelSupport.now)
        let initial = try empty.apply(currentPoll: poll, currentBallot: nil,
            actorID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        let ballot = try #require(initial.ballot)
        #expect(try ballot.filmContent(for: poll).state == .submitted)
        let unchanged = try MovieNightPollCommand.approveFilms(poll: poll, baseline: ballot,
            memberID: FilmPollModelSupport.member, favoriteOptionIDs: [], now: FilmPollModelSupport.now)
        let noChange = try unchanged.apply(currentPoll: poll, currentBallot: ballot,
            actorID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        #expect(noChange.isUnchanged)
        let withdrawal = try MovieNightPollCommand.withdrawFilmFavorites(poll: poll, baseline: ballot,
            memberID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        let withdrawn = try withdrawal.apply(currentPoll: poll, currentBallot: ballot,
            actorID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        let tombstone = try #require(withdrawn.ballot)
        #expect(try tombstone.filmContent(for: poll).state == .withdrawn)
        #expect(tombstone.revision != ballot.revision)
        #expect(throws: MovieNightPollError.conflict) {
            _ = try empty.apply(currentPoll: poll, currentBallot: tombstone,
                actorID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        }
    }

    @Test func twentyFavoritesAndUUIDDeduplicationHaveNoArtificialThreeVoteLimit() throws {
        let movies = (0..<20).map { FilmPollModelSupport.movie(title: "Film \($0)") }
        let event = FilmPollModelSupport.event()
        let options = movies.map { MovieNightPollFilmOption(movieRef: .init(movie: $0)) }
        let command = try MovieNightPollCommand.createFilmPoll(event: event, creatorID: FilmPollModelSupport.creator,
            title: "Auswahl", options: options + [options[0]], now: FilmPollModelSupport.now)
        guard case .create(let poll) = command.mutation else { Issue.record("Expected create"); return }
        #expect(try poll.filmContent().options == options)
        let ballot = try FilmPollModelSupport.ballot(poll: poll, favorites: options.map(\.id) + [options[0].id])
        #expect(try ballot.filmContent(for: poll).favoriteOptionIDs.count == 20)
        #expect(throws: MovieNightPollError.self) {
            _ = try FilmPollModelSupport.poll(movies: movies + [FilmPollModelSupport.movie()])
        }
        #expect(throws: MovieNightPollError.self) { _ = try FilmPollModelSupport.poll(movies: [movies[0]]) }
    }

    @Test func stableRequestAndOperationIdentityCannotAllocateAnotherPollOnRetry() throws {
        let event = FilmPollModelSupport.event()
        let options = [FilmPollModelSupport.movie(), FilmPollModelSupport.movie()].map {
            MovieNightPollFilmOption(movieRef: .init(movie: $0))
        }
        let operation = UUID()
        let request = try MovieNightFilmPollCreationRequest(event: event, creatorID: FilmPollModelSupport.creator,
            title: "Auswahl", options: options, operationID: operation, now: FilmPollModelSupport.now)
        let retry = request.command
        #expect(retry == request.command)
        #expect(retry.pollID == operation)
        let rebuilt = try MovieNightPollCommand.createFilmPoll(event: event, creatorID: FilmPollModelSupport.creator,
            title: "Auswahl", options: options, operationID: operation, now: FilmPollModelSupport.now.addingTimeInterval(1))
        #expect(rebuilt.pollID == retry.pollID)
        guard case .create(let poll) = retry.mutation else { Issue.record("Expected create"); return }
        #expect(throws: MovieNightPollError.conflict) {
            _ = try rebuilt.apply(currentPoll: poll, currentBallot: nil,
                actorID: FilmPollModelSupport.creator, now: FilmPollModelSupport.now.addingTimeInterval(1))
        }
    }
}
