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
            var checkpointCanFinish = false
            var wasDismissed = false
            handoff.register(id: ratingID, close: { checkpointCanFinish }, dismiss: { wasDismissed = true })
            handoff.request({
                guard route.isCurrent else { return }
                shell.apply(.movieNight(route.eventID), context: route.context)
            }, admission: { route.isCurrent })
            try await dataSafetyEventually("Der offene Ratingeditor hält die Ergebnisnavigation am Checkpoint.") { handoff.checkpointFailed }
            #expect(!wasDismissed && shell.clubPath.isEmpty)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            checkpointCanFinish = true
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
