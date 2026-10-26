import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollBallotSurfaceTests {
    @Test func unansweredEmptyWithdrawalAndMultipleFavoritesRemainDistinctAcrossFileReads() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            let options = try poll.filmContent().options
            let before = try await f.local.loadConfirmed()
            #expect(model.intendedState == nil && !model.hasChanges && !model.canSave)
            #expect(await model.save() == nil)
            let unopened = try await f.local.loadConfirmed()
            #expect(unopened == before)

            model.chooseNoFavorites()
            #expect(model.intendedState == .submitted && model.favoriteOptionIDs.isEmpty && model.canSave)
            let emptyOutcome = await model.save()
            let empty = try #require(model.ballotBaseline)
            let emptyContent = try empty.filmContent(for: poll)
            #expect(emptyOutcome == .confirmed(empty.revision))
            #expect(emptyContent.state == .submitted && emptyContent.favoriteOptionIDs.isEmpty)
            #expect(!model.hasChanges && !model.canSave && model.canWithdraw)

            let reopened = FilmPollUISupport.ballot(poll, f)
            #expect(reopened.intendedState == .submitted && reopened.favoriteOptionIDs.isEmpty)
            let withdrawalOutcome = await reopened.withdraw()
            let withdrawn = try #require(reopened.ballotBaseline)
            let withdrawal = try withdrawn.filmContent(for: poll)
            #expect(withdrawalOutcome == .confirmed(withdrawn.revision))
            #expect(withdrawal.state == .withdrawn && withdrawal.favoriteOptionIDs.isEmpty)
            #expect(withdrawn.revision != empty.revision)
            let evaluation = try MovieNightFilmPollEvaluation.project(poll: poll,
                ballots: f.nights.pollBallotsByGroup[f.group] ?? [],
                currentMemberIDs: [f.member.id, f.namesake.id], ownMemberID: f.member.id,
                candidates: .init(groupID: f.group, backlogMovies: f.movies.backlogMovies))
            #expect(evaluation.respondedMemberIDs.isEmpty)
            #expect(evaluation.openMemberIDs.contains(f.member.id))
            #expect(evaluation.withdrawnMemberIDs == [f.member.id])

            reopened.toggleFavorite(options[0].id)
            reopened.toggleFavorite(options[1].id)
            #expect(reopened.favoriteOptionIDs == Set(options.map(\.id)))
            _ = await reopened.save()
            let snapshot = try await f.local.loadConfirmed()
            let saved = try #require(snapshot.pollBallotsByGroup[f.group]?.first)
            let savedContent = try saved.filmContent(for: poll)
            #expect(savedContent.state == .submitted)
            #expect(Set(savedContent.favoriteOptionIDs) == Set(options.map(\.id)))
            #expect(snapshot.pollRecords.count == 4)
            #expect(snapshot.eventsByGroup == before.eventsByGroup)
            #expect(snapshot.responsesByGroup == before.responsesByGroup)
            #expect(snapshot.presetsByGroup == before.presetsByGroup)
            #expect(f.movies.movies == [f.watched])
        }
    }

    @Test func sameMemberConflictRetainsLocalSetUntilExplicitReviewWithoutUnion() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let first = FilmPollUISupport.ballot(poll, f)
            let second = FilmPollUISupport.ballot(poll, f)
            let options = try poll.filmContent().options
            first.toggleFavorite(options[0].id)
            second.toggleFavorite(options[1].id)
            _ = await first.save()
            #expect(second.requiresReview && !second.canSave)
            #expect(second.favoriteOptionIDs == [options[1].id])
            #expect(await second.save() == nil)
            second.reviewLatest()
            #expect(!second.requiresReview && second.canSave)
            #expect(second.favoriteOptionIDs == [options[1].id])
            _ = await second.save()
            let snapshot = try await f.local.loadConfirmed()
            let saved = try #require(snapshot.pollBallotsByGroup[f.group]?.first)
            let content = try saved.filmContent(for: poll)
            #expect(content.favoriteOptionIDs == [options[1].id])
            #expect(snapshot.pollBallotsByGroup[f.group]?.count == 1)
            #expect(snapshot.pollRecords.count == 3)
        }
    }

    @Test func anotherMemberAnswerDoesNotInvalidateOwnUnsavedFavorites() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            let own = FilmPollUISupport.ballot(poll, f)
            own.toggleFavorite(options[0].id)
            let peer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.namesake.id, favoriteOptionIDs: [options[1].id], now: PollTestSupport.now)
            _ = try await FilmPollTestSupport.commit(peer, actor: f.namesake.id, to: f.local)
            let peerSnapshot = try await f.local.loadConfirmed()
            f.nights.pollBallotsByGroup = peerSnapshot.pollBallotsByGroup
            #expect(!own.requiresReview && own.canSave)
            _ = await own.save()
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.count == 2)
            let evaluation = try MovieNightFilmPollEvaluation.project(poll: poll,
                ballots: snapshot.pollBallotsByGroup[f.group] ?? [],
                currentMemberIDs: [f.member.id, f.namesake.id], ownMemberID: f.member.id,
                candidates: .init(groupID: f.group, backlogMovies: f.movies.backlogMovies))
            #expect(evaluation.respondedMemberIDs.count == 2 && evaluation.openMemberIDs.isEmpty)
            let everyFilmHasOneVote = evaluation.options.allSatisfy { $0.votes == 1 }
            #expect(everyFilmHasOneVote)
            #expect(evaluation.leadingSelectableOptionIDs.count == 2)
        }
    }
}
