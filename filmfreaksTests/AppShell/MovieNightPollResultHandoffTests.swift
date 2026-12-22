import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollResultHandoffTests {
    @Test func resultLinkWaitsForThePollHostsActualRemoval() async throws {
        try await withPlanningFixture { f in
            let route = try route(f)
            let shell = AppShellState()
            shell.activate(context: route.context)
            let handoff = AppRatingHandoffCoordinator()
            let hostID = UUID()
            var askedToDismiss = false
            handoff.register(id: hostID, close: { true }, dismiss: { askedToDismiss = true })
            handoff.request({
                guard route.isCurrent else { return }
                shell.apply(.movieNight(route.eventID), context: route.context)
            }, admission: { route.isCurrent })
            try await dataSafetyEventually("Die Ergebnisnavigation erreicht die tatsächliche Poll-Schließgrenze.") { askedToDismiss }
            #expect(shell.clubPath.isEmpty)
            handoff.didDismiss(id: UUID())
            #expect(shell.clubPath.isEmpty)
            handoff.didDismiss(id: hostID)
            let destination = AppClubDestination.movieNight(AppMovieNightSelection(eventID: route.eventID, context: route.context))
            #expect(shell.clubPath == [destination])
        }
    }

    @Test func aRatingEditorOpenedAfterFinalizationStillRequiresItsCheckpointAndOriginalProfile() async throws {
        try await withPlanningFixture { f in
            let route = try route(f)
            let shell = AppShellState()
            shell.activate(context: route.context)
            let handoff = AppRatingHandoffCoordinator()
            let ratingID = UUID()
            let checkpoint = ResultHandoffCheckpoint()
            var wasDismissed = false
            handoff.register(id: ratingID, close: { checkpoint.canFinish }, dismiss: { wasDismissed = true })
            handoff.request({
                guard route.isCurrent else { return }
                shell.apply(.movieNight(route.eventID), context: route.context)
            }, admission: { route.isCurrent })
            try await dataSafetyEventually("Der offene Ratingeditor hält die Ergebnisnavigation am Checkpoint.") { handoff.checkpointFailed }
            #expect(!wasDismissed && shell.clubPath.isEmpty)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            checkpoint.canFinish = true
            handoff.retry()
            try await dataSafetyEventually("Die veraltete Ergebnisnavigation wird nach dem Checkpoint abgewiesen.") { !handoff.hasPendingRequest }
            #expect(!wasDismissed && shell.clubPath.isEmpty)
            #expect(handoff.activeSessionID == ratingID && !route.isCurrent)
        }
    }

    private func route(_ f: CompletionWorkflowFixture) throws -> MovieNightPollResultRoute {
        let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
        let option = try poll.dateContent().options[0]
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: [], now: PollTestSupport.now)
        let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
        f.nights.pollsByGroup[f.group] = [resolved]
        f.nights.eventsByGroup[f.group] = [f.event, plan.resultEvent]
        guard let route = MovieNightPollResultRoute(poll: resolved, movies: f.movies, users: f.users, nights: f.nights) else {
            throw MovieNightPollError.conflict
        }
        return route
    }
}

@MainActor
private final class ResultHandoffCheckpoint {
    var canFinish = false
}

extension MovieNightPollResultHandoffTests {
    @Test func answerAndDecisionUseOneWindowOwnerAndOnlyTheConfirmedReservedResultCanOpen() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f, note: "Popcorn mitbringen")
            let answers = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users, now: { PollTestSupport.now })
            let option = try PollFinalizationTestSupport.option(poll, at: 1)
            answers.set(.yes, for: option.id)
            let handoff = AppRatingHandoffCoordinator()
            let detail = MovieNightPollHandoffRegistration()
            let comparison = MovieNightPollHandoffRegistration()
            defer { detail.deactivate(); comparison.deactivate() }
            detail.activate(id: answers.id, coordinator: handoff, close: { !answers.isProtected }, dismiss: {})
            let request = try #require(MovieNightPollDecisionRequest(answers))
            let opened = await request.resolve(.save, movies: f.movies)
            let decision = try #require(opened)
            var needsDismissal = false
            comparison.activate(id: decision.id, coordinator: handoff, close: { !decision.protectsDismissal },
                dismiss: { needsDismissal = true })
            #expect(detail.isRegistered && !comparison.isRegistered && handoff.activeSessionID == answers.id)
            detail.deactivate()
            try await dataSafetyEventually("Die Entscheidung wartet auf die Freigabe der Antwortansicht.") {
                comparison.isRegistered && handoff.activeSessionID == decision.id
            }
            decision.select(option.id)
            let prepared = decision.prepareConfirmation()
            try #require(prepared)
            let plan = try #require(decision.submission)
            #expect(decision.protectsDismissal && plan.resultEvent.id == poll.resultEventID)
            let before = MovieNightPollResultRoute(poll: poll, movies: f.movies, users: f.users, nights: f.nights)
            #expect(before == nil)
            await decision.save(confirmedOperationID: plan.operationID)
            let latest = try #require(decision.latest)
            let target = MovieNightPollResultRoute(poll: latest, movies: f.movies, users: f.users, nights: f.nights)
            let route = try #require(target)
            #expect(route.eventID == poll.resultEventID && decision.isComplete && !decision.protectsDismissal)
            let events = f.nights.events(for: f.group).filter { $0.id == route.eventID }
            #expect(events == [plan.resultEvent])
            #expect(plan.resultEvent.note == poll.title + "\n\nPopcorn mitbringen")
            #expect(plan.resultEvent.suggestedMovie == nil && plan.resultEvent.proposedStart == option.startDate)
            for member in f.users.users {
                let participation = f.nights.response(for: f.group, eventId: route.eventID, userId: member.id)
                #expect(participation == nil)
            }
            var destination: UUID?
            handoff.request({ destination = route.eventID }, admission: { route.isCurrent })
            try await dataSafetyEventually("Der Ergebnislink wartet auf das Ende der Auswahl.") { needsDismissal }
            #expect(destination == nil)
            comparison.deactivate()
            #expect(destination == poll.resultEventID && handoff.activeSessionID == nil)
        }
    }
}
