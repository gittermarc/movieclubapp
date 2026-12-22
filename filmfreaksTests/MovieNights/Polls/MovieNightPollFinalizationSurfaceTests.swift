import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationSurfaceTests {
    @Test func explicitNonleadingChoiceKeepsTheReviewedSnapshotAndStableRetry() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let ballot = try PollTestSupport.ballot(poll: poll, memberID: f.member.id)
            f.nights.pollBallotsByGroup[f.group] = [ballot]
            var received: [MovieNightPollFinalizationPlan] = []
            let model = model(poll, f, perform: { plan, _ in
                received.append(plan)
                return .storageFailure("Verbindung prüfen")
            })
            let options = try poll.dateContent().options
            let nonleading = options[1]
            #expect(model.comparison?.evaluation?.options.last?.option.id == nonleading.id)
            #expect(model.selectedOptionID == nil && !model.canConfirm)
            model.select(nonleading.id)
            #expect(model.prepareConfirmation())
            let first = try #require(model.submission)
            #expect(first.selectedOptionID == nonleading.id)
            #expect(first.evaluation == model.comparison?.evaluation)
            #expect(!model.isResuming && !model.canSelect && model.canConfirm)
            await model.save()
            #expect(model.isResuming)
            model.cancelConfirmation()
            #expect(model.submission == first)
            await model.save()
            #expect(received == [first, first])
            #expect(model.submission == first && !model.canSelect)
            #expect(f.nights.events(for: f.group) == [f.event])
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func lateBallotRequiresExplicitReviewInsteadOfChangingTheConfirmation() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = model(poll, f)
            let option = try poll.dateContent().options[0]
            model.select(option.id)
            let shown = model.comparison?.evaluation
            let ballot = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id)
            f.nights.pollBallotsByGroup[f.group] = [ballot]

            #expect(!model.prepareConfirmation())
            #expect(model.requiresReview && model.submission == nil)
            #expect(model.comparison?.evaluation == shown)
            #expect(f.nights.events(for: f.group) == [f.event])
        }
    }

    @Test func elapsedOptionIsDisabledAndAProfileRoundTripRetiresTheConsumer() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let options = try poll.dateContent().options
            let model = model(poll, f, now: { options[0].startDate })
            model.select(options[0].id)
            #expect(model.selectedOptionID == nil && !model.canConfirm)
            model.select(options[1].id)
            #expect(model.canConfirm)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            #expect(!model.isCurrent && !model.canConfirm)
            #expect(!model.prepareConfirmation() && model.submission == nil)
            #expect(f.nights.events(for: f.group) == [f.event])
        }
    }

    @Test func frozenResultDoesNotFollowLateBallotsAndUsesOnlyReservedTarget() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let option = try poll.dateContent().options[1]
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
                ballots: [], now: PollTestSupport.now)
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            f.nights.pollsByGroup[f.group] = [resolved]
            f.nights.eventsByGroup[f.group] = [f.event, plan.resultEvent]
            let route = try #require(MovieNightPollResultRoute(poll: resolved,
                movies: f.movies, users: f.users, nights: f.nights))
            let late = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id)
            f.nights.pollBallotsByGroup[f.group] = [late]
            let storedPlan = try resolved.finalizationPlan()
            #expect(storedPlan?.evaluation == plan.evaluation)
            #expect(route.eventID == poll.resultEventID && route.isCurrent)
            f.nights.eventsByGroup[f.group] = [f.event]
            f.nights.eventsByGroup[f.group] = [f.event, plan.resultEvent]
            #expect(!route.isCurrent)
        }
    }

    @Test func reopeningBeforeCloudClaimAdoptsTheDurableOriginalIntent() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let option = try poll.dateContent().options[1]
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
                ballots: [], now: PollTestSupport.now)
            let receipt = try await f.local.commitFinalizationIntent(plan,
                activationID: f.movies.ratingWriteContext.activationID, profileActivationID: f.users.groupActivationID,
                permit: MovieNightCompletionPermit())
            f.nights.pollFinalizations = receipt.snapshot.pollFinalizations
            let late = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id)
            f.nights.pollBallotsByGroup[f.group] = [late]
            let reopened = model(poll, f)
            #expect(reopened.submission == plan && reopened.selectedOptionID == option.id)
            #expect(reopened.isResuming && reopened.canRetire)
            #expect(!reopened.canSelect && reopened.prepareConfirmation())
            #expect(reopened.submission?.evaluation == plan.evaluation)
            #expect(f.nights.events(for: f.group) == [f.event])
        }
    }

    @Test func onlyExplicitRetirementOfAnUnclaimedIntentAllowsAFreshReviewedChoice() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let options = try poll.dateContent().options
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: options[0].id,
                actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
                ballots: [], now: PollTestSupport.now)
            let receipt = try await f.local.commitFinalizationIntent(plan,
                activationID: f.movies.ratingWriteContext.activationID, profileActivationID: f.users.groupActivationID,
                permit: MovieNightCompletionPermit())
            f.nights.pollFinalizations = receipt.snapshot.pollFinalizations
            let reopened = model(poll, f)
            #expect(reopened.canRetire)
            reopened.cancelConfirmation()
            #expect(reopened.submission == plan)
            await reopened.retireSelection()
            #expect(reopened.submission == nil && reopened.selectedOptionID == nil)
            #expect(reopened.requiresReview && !reopened.canSelect && !reopened.canConfirm)
            let stored = try await f.local.loadConfirmed()
            let retired = try #require(stored.pollFinalizations.first(where: { $0.plan == plan }))
            #expect(retired.isRetired && retired.phase == .intent)
            let refresh: AppRefreshAction = { _, context in AppRefreshResult(context: context, status: .localOnly) }
            await reopened.refresh(refresh)
            #expect(!reopened.requiresReview && reopened.canSelect && !reopened.isResuming)
            reopened.select(options[1].id)
            #expect(reopened.prepareConfirmation())
            #expect(reopened.submission?.operationID != plan.operationID)
            #expect(reopened.submission?.selectedOptionID == options[1].id)
            let anotherOpening = model(poll, f)
            #expect(anotherOpening.submission == nil)
            #expect(f.nights.events(for: f.group) == [f.event])
        }
    }

    func seed(_ f: CompletionWorkflowFixture) async throws -> MovieNightPoll {
        let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
        let command = MovieNightPollCommand(id: poll.revision, mutation: .create(poll))
        let result = await f.nights.performPoll(command, authority: f.planningAuthority(), now: PollTestSupport.now)
        #expect(result == .confirmed(command.id))
        return poll
    }

    func model(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture,
                       now: @escaping @MainActor () -> Date = { PollTestSupport.now },
                       perform: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPlanningAuthority) async -> MovieNightPollOutcome)? = nil) -> MovieNightPollFinalizationModel {
        MovieNightPollFinalizationModel(poll: poll, authority: f.planningAuthority(), movies: f.movies,
            nights: f.nights, users: f.users, makeAuthority: { f.planningAuthority() }, now: now, perform: perform)
    }
}
