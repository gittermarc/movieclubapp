import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollFinalizationSurfaceTests {
    @Test func currentMembershipRoundTripInvalidatesTheUncommittedSpinGeneration() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            let before = try await f.local.loadConfirmed()
            let generation = model.inputGeneration
            model.spin()
            #expect(model.isSpinning)
            let members = f.users.users
            f.users.users = [f.member]
            let retiredGeneration = model.inputGeneration
            #expect(retiredGeneration != generation)
            #expect(model.requiresReview)
            #expect(!model.isSpinning)
            f.users.users = members
            #expect(model.inputGeneration != retiredGeneration)
            #expect(model.requiresReview)
            #expect(!model.isSpinning)
            #expect(model.selectedOptionID == nil)
            #expect(!model.authority.isCurrent)
            #expect(!model.canConfirm)
            #expect(!model.prepareConfirmation())
            let saved = try await f.local.loadConfirmed()
            #expect(saved == before)
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(saved.pollFinalizations.isEmpty)
            model.stopAnimation()
        }
    }

    @Test func unchangedMemberIDsDoNotRetireASpinForReorderingOrRenaming() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            let before = try await f.local.loadConfirmed()
            let generation = model.inputGeneration
            model.spin()
            #expect(model.isSpinning)
            let members = f.users.users
            f.users.users = members
            f.users.users = Array(members.reversed())
            var renamed = members
            renamed[0].name += " umbenannt"
            f.users.users = renamed
            #expect(model.inputGeneration == generation)
            #expect(!model.requiresReview)
            #expect(model.isSpinning)
            #expect(model.authority.isCurrent)
            let saved = try await f.local.loadConfirmed()
            #expect(saved == before)
            model.stopAnimation()
        }
    }

    @Test func membershipChangeRetainsAnAcceptedResultWithoutRevivingItsOldAuthority() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            model.spin(reduceMotion: true)
            try await dataSafetyEventually("Reduced Motion result is ready for explicit confirmation") {
                !model.isSpinning && model.winningCandidate != nil
            }
            #expect(model.prepareConfirmation())
            await model.save()
            let submission = try #require(model.submission)
            #expect(model.outcome == .confirmed(submission.operationID))
            let before = try await f.local.loadConfirmed()
            let generation = model.inputGeneration
            let members = f.users.users
            f.users.users = [f.member]
            f.users.users = members
            #expect(model.submission == submission)
            #expect(model.selectedOptionID == submission.selectedOptionID)
            #expect(model.method == submission.filmDecision?.method)
            #expect(model.inputGeneration == generation)
            #expect(!model.authority.isCurrent)
            #expect(!model.canConfirm)
            let saved = try await f.local.loadConfirmed()
            #expect(saved == before)
            model.stopAnimation()
        }
    }

    @Test func reducedMotionDrawNeedsConfirmationAndKeepsTheExactResultAfterRestart() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            model.spin(reduceMotion: true)
            try await dataSafetyEventually("Reduced Motion spin exposes its engine result") {
                !model.isSpinning && model.winningCandidate != nil
            }
            let selected = try #require(model.selectedOptionID)
            let winner = try #require(model.winningCandidate)
            #expect(model.method == .noVotesRoulette)
            let spunOnly = try await f.local.loadConfirmed()
            #expect(spunOnly.eventsByGroup[f.group] == [f.event])
            #expect(spunOnly.pollFinalizations.isEmpty)
            #expect(model.prepareConfirmation())
            await model.save()
            let submitted = try #require(model.submission)
            #expect(model.outcome == .confirmed(submitted.operationID))
            await f.restart()
            let storedPoll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let restored = FilmFinalizationTestSupport.model(storedPoll, fixture: f)
            #expect(restored.selectedOptionID == selected)
            #expect(restored.selectedMovie?.movieId == winner.id)
            #expect(restored.method == .noVotesRoulette)
            #expect(restored.submission == submitted)
            #expect(!restored.canSpin)
            model.stopAnimation()
            restored.stopAnimation()
        }
    }

    @Test func uniqueLeaderIsProposedAndOnlyExplicitConfirmationWritesTheExistingEvent() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            try await FilmFinalizationTestSupport.vote(poll, fixture: f, options: [options[1].id])
            f.persistence.flushPendingWritesForTesting()
            let before = try await f.local.loadConfirmed()
            let bytesBefore = try FilmFinalizationTestSupport.nonNightFileBytes(f)
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            #expect(model.selectedOptionID == options[1].id)
            #expect(model.method == .leader)
            #expect(!model.canSpin)
            let previewOnly = try await f.local.loadConfirmed()
            #expect(previewOnly.eventsByGroup == before.eventsByGroup)
            #expect(previewOnly.pollFinalizations.isEmpty)
            #expect(model.prepareConfirmation())
            let preparedOnly = try await f.local.loadConfirmed()
            #expect(preparedOnly.eventsByGroup == before.eventsByGroup)
            #expect(preparedOnly.pollFinalizations.isEmpty)
            await model.save()
            let plan = try #require(model.submission)
            #expect(model.outcome == .confirmed(plan.operationID))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group]?.count == 1)
            #expect(saved.eventsByGroup[f.group]?.first?.id == f.event.id)
            #expect(saved.eventsByGroup[f.group]?.first?.suggestedMovie?.movieId == options[1].movieRef.movieId)
            #expect(saved.responsesByGroup == before.responsesByGroup)
            #expect(saved.presetsByGroup == before.presetsByGroup)
            let bytesAfter = try FilmFinalizationTestSupport.nonNightFileBytes(f)
            #expect(bytesAfter == bytesBefore)
        }
    }

    @Test func tieNeedsExplicitChoiceAndDoesNotOfferAnUnderperformingFilm() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            try await FilmFinalizationTestSupport.vote(poll, fixture: f, options: options.map(\.id))
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            #expect(model.selectedOptionID == nil)
            #expect(model.canSpin)
            #expect(!model.canConfirm)
            model.select(options[1].id)
            #expect(model.selectedOptionID == options[1].id)
            #expect(model.method == .tieChoice)
            #expect(model.canConfirm)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(saved.pollFinalizations.isEmpty)
        }
    }

    @Test func noVotesRouletteDoesNotWriteAndNewBallotInvalidatesTheRunningSpin() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            let model = FilmFinalizationTestSupport.model(poll, fixture: f)
            #expect(!model.hasVotes && model.canSpin && !model.canConfirm)
            model.select(options[0].id)
            #expect(model.selectedOptionID == nil)
            let before = try await f.local.loadConfirmed()
            model.spin()
            #expect(model.isSpinning)
            #expect(model.selectedOptionID == nil)
            let duringSpin = try await f.local.loadConfirmed()
            #expect(duringSpin == before)
            try await FilmFinalizationTestSupport.vote(poll, fixture: f, options: [options[0].id])
            #expect(!model.isSpinning)
            #expect(model.winningCandidate == nil)
            #expect(model.selectedOptionID == nil)
            #expect(model.requiresReview && !model.canConfirm)
            #expect(!model.prepareConfirmation())
            model.reviewLatest()
            #expect(model.selectedOptionID == options[0].id)
            #expect(model.method == .leader)
            let after = try await f.local.loadConfirmed()
            #expect(after.eventsByGroup == before.eventsByGroup)
            #expect(after.pollFinalizations.isEmpty)
            model.stopAnimation()
        }
    }

    @Test func disappearingCandidateAndActivationRoundTripCannotConfirmOldSpin() async throws {
        for source in ["candidate", "group", "profile"] {
            try await withPlanningFixture { f in
                let poll = try await FilmPollTestSupport.seed(f)
                let model = FilmFinalizationTestSupport.model(poll, fixture: f)
                model.spin()
                #expect(model.isSpinning)
                switch source {
                case "candidate": f.movies.backlogMovies = []
                case "group":
                    f.activate("completion-other")
                    f.activate(f.group)
                default:
                    f.users.selectedUser = f.namesake
                    f.users.selectedUser = f.member
                }
                #expect(!model.canConfirm)
                #expect(!model.prepareConfirmation())
                await model.save()
                let saved = try await f.local.loadConfirmed()
                #expect(saved.eventsByGroup[f.group] == [f.event])
                #expect(saved.pollFinalizations.isEmpty)
                model.stopAnimation()
            }
        }
    }
}
