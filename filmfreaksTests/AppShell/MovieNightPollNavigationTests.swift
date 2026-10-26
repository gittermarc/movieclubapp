import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollNavigationTests {
    @Test func explicitPollRouteUsesExistingClubStackWithoutAnEventSelection() {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "poll-club", activationID: UUID())
        state.activate(context: context)
        state.selectedTab = .movies

        let applied = state.apply(.polls, context: context)

        #expect(applied)
        #expect(state.selectedTab == .club)
        #expect(state.clubPath == [.polls])
        #expect(state.movieSelection == nil)
        #expect(state.presentation == nil)
        #expect(AppTab.allCases == [.club, .movies, .discover, .stats, .settings])
    }

    @Test func clubPollActionDoesNotRequireOrInventAHomeFocusNight() {
        let fixture = ClubHomeTestFixture()
        let input = fixture.input()
        let snapshot = ClubHomeSnapshotBuilder.build(input: input)
        let request = ClubHomeActionRequest(context: input.context, action: .polls)

        let resolution = ClubHomeActionResolver.resolve(request, input: input)

        #expect(snapshot.nextMovieNight == nil)
        #expect(resolution == .navigate(.polls))
        #expect(input.events.isEmpty)
    }

    @Test func returnedGroupCannotReviveAnEarlierPollNavigation() {
        let state = AppShellState()
        let first = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let middle = MovieRatingWriteContext(groupId: "b", activationID: UUID())
        let returned = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: first)
        state.request(.polls)
        let original = state.pendingIntent

        state.activate(context: middle)
        state.activate(context: returned)

        #expect(original?.intent == .polls)
        #expect(original?.context == first)
        #expect(state.pendingIntent == nil)
        #expect(!state.apply(.polls, context: first))
        #expect(state.clubPath.isEmpty)
        #expect(state.apply(.polls, context: returned))
        #expect(state.clubPath == [.polls])
    }

    @Test func stalePersonalHomeContextCannotOpenPolls() {
        let fixture = ClubHomeTestFixture()
        let original = fixture.context()
        let request = ClubHomeActionRequest(context: original, action: .polls)
        let replacement = User(id: fixture.uuid(99), name: "Anderes Mitglied")
        let latest = fixture.input(context: fixture.context(selected: replacement,
            members: [fixture.member, replacement]))

        let resolution = ClubHomeActionResolver.resolve(request, input: latest)

        guard case .unavailable(let message) = resolution else {
            Issue.record("Poll navigation must retain its original personal Home context")
            return
        }
        #expect(!message.isEmpty)
    }

    @Test func pollRouteWaitsForSuccessfulRatingCheckpointAndActualDismissal() async throws {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "poll-club", activationID: UUID())
        state.activate(context: context)
        let handoff = AppRatingHandoffCoordinator()
        let sessionID = UUID()
        var dismissed = false
        let registered = handoff.register(id: sessionID, close: { true }, dismiss: { dismissed = true })
        #expect(registered)

        handoff.request { state.apply(.polls, context: context) }
        try await dataSafetyEventually("Poll route did not reach existing rating dismissal boundary") { dismissed }

        #expect(state.clubPath.isEmpty)
        handoff.didDismiss(id: UUID())
        #expect(state.clubPath.isEmpty)
        handoff.didDismiss(id: sessionID)
        #expect(state.clubPath == [.polls])
        #expect(handoff.activeSessionID == nil)
    }

    @Test func failedRatingCheckpointRetainsEditorAndRejectsLaterStalePollRoute() async throws {
        let state = AppShellState()
        let first = MovieRatingWriteContext(groupId: "poll-club", activationID: UUID())
        state.activate(context: first)
        let handoff = AppRatingHandoffCoordinator()
        let sessionID = UUID()
        var canClose = false
        var dismissed = false
        handoff.register(id: sessionID, close: { canClose }, dismiss: { dismissed = true })

        handoff.request { state.apply(.polls, context: first) }
        try await dataSafetyEventually("Rating checkpoint failure was not retained") { handoff.checkpointFailed }
        #expect(handoff.activeSessionID == sessionID)
        #expect(!dismissed)
        #expect(state.clubPath.isEmpty)

        state.activate(context: MovieRatingWriteContext(groupId: "other", activationID: UUID()))
        state.activate(context: MovieRatingWriteContext(groupId: "poll-club", activationID: UUID()))
        canClose = true
        handoff.retry()
        try await dataSafetyEventually("Retried rating checkpoint did not finish") { dismissed }
        handoff.didDismiss(id: sessionID)

        #expect(state.clubPath.isEmpty)
        #expect(!handoff.hasPendingRequest)
    }
}
