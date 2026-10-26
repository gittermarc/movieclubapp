import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollWinnerRuleTests {
    @Test func leaderTieAndNoVotesRequireTheirExplicitSelectionMethod() throws {
        let movies = (0..<3).map { FilmPollModelSupport.movie(title: "Film \($0)") }
        let poll = try FilmPollModelSupport.poll(movies: movies)
        let options = try poll.filmContent().options
        let candidates = MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: movies)
        let creator = FilmPollModelSupport.creator
        let member = FilmPollModelSupport.member
        let first = try FilmPollModelSupport.ballot(poll: poll, memberID: creator,
            favorites: [options[0].id])
        let leader = try project(poll, ballots: [first], candidates: candidates)
        let leaderPool = MovieNightFilmPollDecisionPool(evaluation: leader)
        #expect(leaderPool.hasVotes && !leaderPool.isTie)
        #expect(leaderPool.optionIDs == [options[0].id])
        try leaderPool.validate(optionID: options[0].id, method: .leader)
        #expect(throws: (any Error).self) {
            try leaderPool.validate(optionID: options[1].id, method: .leader)
        }
        #expect(throws: (any Error).self) {
            try leaderPool.validate(optionID: options[0].id, method: .noVotesRoulette)
        }
        let second = try FilmPollModelSupport.ballot(poll: poll, memberID: member,
            favorites: [options[1].id])
        let tie = try project(poll, ballots: [first, second], candidates: candidates)
        let tiePool = MovieNightFilmPollDecisionPool(evaluation: tie)
        #expect(tiePool.hasVotes && tiePool.isTie)
        #expect(Set(tiePool.optionIDs) == Set([options[0].id, options[1].id]))
        try tiePool.validate(optionID: options[0].id, method: .tieChoice)
        try tiePool.validate(optionID: options[1].id, method: .tieRoulette)
        #expect(throws: (any Error).self) {
            try tiePool.validate(optionID: options[2].id, method: .tieChoice)
        }
        let none = try project(poll, ballots: [], candidates: candidates)
        let noVotesPool = MovieNightFilmPollDecisionPool(evaluation: none)
        #expect(!noVotesPool.hasVotes)
        #expect(Set(noVotesPool.optionIDs) == Set(options.map(\.id)))
        try noVotesPool.validate(optionID: options[2].id, method: .noVotesRoulette)
        #expect(throws: (any Error).self) {
            try noVotesPool.validate(optionID: options[0].id, method: .leader)
        }
    }

    @Test func removedFavoritesAndFormerMembersCannotProduceAnEligibleWinner() throws {
        let movies = [FilmPollModelSupport.movie(), FilmPollModelSupport.movie()]
        let poll = try FilmPollModelSupport.poll(movies: movies)
        let options = try poll.filmContent().options
        let removedVote = try FilmPollModelSupport.ballot(poll: poll,
            memberID: FilmPollModelSupport.creator, favorites: [options[0].id])
        let formerVote = try FilmPollModelSupport.ballot(poll: poll, memberID: UUID(),
            favorites: [options[1].id])
        let candidates = MovieNightFilmPollCandidates(groupID: poll.groupId,
            backlogMovies: [movies[1]])
        let evaluation = try project(poll, ballots: [removedVote, formerVote], candidates: candidates)
        let pool = MovieNightFilmPollDecisionPool(evaluation: evaluation)
        #expect(pool.optionIDs == [options[1].id])
        #expect(!pool.hasVotes)
        #expect(evaluation.options.first?.votes == 1)
        try pool.validate(optionID: options[1].id, method: .noVotesRoulette)
        #expect(throws: (any Error).self) {
            try pool.validate(optionID: options[0].id, method: .leader)
        }
        let absent = MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: [])
        let emptyEvaluation = try project(poll, ballots: [removedVote], candidates: absent)
        let emptyPool = MovieNightFilmPollDecisionPool(evaluation: emptyEvaluation)
        #expect(emptyPool.optionIDs.isEmpty)
        #expect(throws: (any Error).self) {
            try emptyPool.validate(optionID: options[0].id, method: .noVotesRoulette)
        }
    }

    @Test func persistedRouletteDecisionNeverRunsAnotherDrawOnDecodeOrRetry() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let bytes = try JSONEncoder().encode(plan)
            let decoded = try JSONDecoder().decode(MovieNightPollFinalizationPlan.self, from: bytes)
            #expect(decoded.operationID == plan.operationID)
            #expect(decoded.selectedOptionID == plan.selectedOptionID)
            #expect(decoded.filmDecision?.method == .noVotesRoulette)
            #expect(decoded.filmDecision?.selectedMovie == plan.filmDecision?.selectedMovie)
            let first = try await FilmFinalizationTestSupport.intent(decoded, fixture: f)
            let repeated = try await FilmFinalizationTestSupport.intent(decoded, fixture: f)
            #expect(first.record.plan == repeated.record.plan)
            #expect(repeated.snapshot.pollFinalizations.count == 1)
            #expect(repeated.snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    private func project(_ poll: MovieNightPoll, ballots: [MovieNightPollBallot],
        candidates: MovieNightFilmPollCandidates
    ) throws -> MovieNightFilmPollEvaluation {
        try MovieNightFilmPollEvaluation.project(poll: poll, ballots: ballots,
            currentMemberIDs: [FilmPollModelSupport.creator, FilmPollModelSupport.member],
            ownMemberID: FilmPollModelSupport.creator, candidates: candidates)
    }
}
