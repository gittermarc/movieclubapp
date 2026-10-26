import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollEvaluationTests {
    @Test func currentMembersEmptyAnswersAndWithdrawalStayDistinctWhileTiesRetainOriginalOrder() throws {
        let movies = [FilmPollModelSupport.movie(), FilmPollModelSupport.movie(), FilmPollModelSupport.movie()]
        let poll = try FilmPollModelSupport.poll(movies: movies)
        let options = try poll.filmContent().options
        let creator = FilmPollModelSupport.creator
        let member = FilmPollModelSupport.member
        let joined = UUID()
        let left = UUID()
        let multiple = try FilmPollModelSupport.ballot(poll: poll, memberID: creator,
            favorites: [options[1].id, options[0].id])
        let empty = try FilmPollModelSupport.ballot(poll: poll, memberID: member, favorites: [])
        let old = try FilmPollModelSupport.ballot(poll: poll, memberID: left, favorites: [options[2].id])
        let candidates = MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: movies)
        let members: Set<UUID> = [creator, member, joined]
        let result = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: [multiple, empty, old],
            currentMemberIDs: members, ownMemberID: member, candidates: candidates)
        #expect(result.options.map(\.votes) == [1, 1, 0])
        #expect(result.options.map { $0.option.id } == options.map(\.id))
        #expect(result.leadingSelectableOptionIDs == [options[0].id, options[1].id])
        #expect(Set(result.respondedMemberIDs) == Set([creator, member]))
        #expect(result.openMemberIDs == [joined])
        #expect(result.ownState == .submitted)
        #expect(result.ownFavoriteOptionIDs.isEmpty)
        let withdrawal = try MovieNightPollCommand.withdrawFilmFavorites(poll: poll, baseline: empty, memberID: member,
            now: FilmPollModelSupport.now)
        guard case .ballot(_, _, let withdrawn) = withdrawal.mutation else { Issue.record("Expected ballot"); return }
        let after = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: [multiple, withdrawn, old],
            currentMemberIDs: members, ownMemberID: member, candidates: candidates)
        #expect(after.respondedMemberIDs == [creator])
        #expect(Set(after.openMemberIDs) == Set([member, joined]))
        #expect(after.withdrawnMemberIDs == [member])
        #expect(after.ownState == .withdrawn)
    }

    @Test func unavailableCandidatesKeepHistoricalVotesAndCannotLeadTheSelectablePool() throws {
        let movies = [FilmPollModelSupport.movie(), FilmPollModelSupport.movie(), FilmPollModelSupport.movie()]
        let poll = try FilmPollModelSupport.poll(movies: movies)
        let options = try poll.filmContent().options
        let first = try FilmPollModelSupport.ballot(poll: poll, favorites: [options[0].id, options[1].id])
        let second = try FilmPollModelSupport.ballot(poll: poll, memberID: FilmPollModelSupport.creator,
            favorites: [options[0].id])
        var moved = movies[1]
        moved.groupId = "fremd"
        let candidates = MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: [moved, movies[2]],
            watchedMovies: [movies[0]])
        let result = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: [first, second],
            currentMemberIDs: [FilmPollModelSupport.creator, FilmPollModelSupport.member],
            ownMemberID: FilmPollModelSupport.member, candidates: candidates)
        #expect(result.options.map(\.votes) == [2, 1, 0])
        #expect(result.options.map(\.availability) == [.watched, .outsideGroup, .available])
        #expect(result.leadingSelectableOptionIDs == [options[2].id])
        #expect(result.ownFavoriteOptionIDs == [options[0].id, options[1].id])
        #expect(try poll.filmContent().options == options)
    }

    @Test func conflictingOwnDevicesAreNotUnionedWhileOtherMembersRemainIndependent() throws {
        let movies = [FilmPollModelSupport.movie(), FilmPollModelSupport.movie()]
        let poll = try FilmPollModelSupport.poll(movies: movies)
        let options = try poll.filmContent().options
        let first = try FilmPollModelSupport.ballot(poll: poll, favorites: [options[0].id])
        let second = try FilmPollModelSupport.ballot(poll: poll, favorites: [options[1].id])
        let creator = try FilmPollModelSupport.ballot(poll: poll, memberID: FilmPollModelSupport.creator,
            favorites: [options[0].id])
        let candidates = MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: movies)
        let result = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: [first, second, creator, creator],
            currentMemberIDs: [FilmPollModelSupport.creator, FilmPollModelSupport.member],
            ownMemberID: FilmPollModelSupport.member, candidates: candidates)
        #expect(result.options.map(\.votes) == [1, 0])
        #expect(result.ignoredMembers == [FilmPollModelSupport.member])
        #expect(result.respondedMemberIDs == [FilmPollModelSupport.creator])
        #expect(result.ownState == nil)
        #expect(result.ownFavoriteOptionIDs.isEmpty)
        let command = try MovieNightPollCommand.approveFilms(poll: poll, baseline: first,
            memberID: FilmPollModelSupport.member, favoriteOptionIDs: [], now: FilmPollModelSupport.now)
        #expect(throws: MovieNightPollError.conflict) {
            _ = try command.apply(currentPoll: poll, currentBallot: second,
                actorID: FilmPollModelSupport.member, now: FilmPollModelSupport.now)
        }
    }
}
