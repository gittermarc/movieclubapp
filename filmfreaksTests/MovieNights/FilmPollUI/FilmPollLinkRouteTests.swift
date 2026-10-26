import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollLinkRouteTests {
    @Test(arguments: ["poll", "target", "movie", "suggested", "profile", "group"])
    func readLinksCannotReviveAfterRelevantRemovalOrIdentityRoundTrip(kind: String) async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let eventValue = MovieNightFilmPollLinkRoute(poll: poll, movies: f.movies,
                users: f.users, nights: f.nights, target: .event)
            let movieValue = MovieNightFilmPollLinkRoute(poll: poll, movies: f.movies,
                users: f.users, nights: f.nights, target: .suggestedMovie)
            let eventRoute = try #require(eventValue)
            let movieRoute = try #require(movieValue)
            #expect(eventRoute.isCurrent && movieRoute.isCurrent)
            #expect(eventRoute.eventID == f.event.id && eventRoute.movieID == nil)
            #expect(movieRoute.eventID == f.event.id && movieRoute.movieID == f.backlog.id)
            switch kind {
            case "poll":
                f.nights.pollsByGroup[f.group] = []
                f.nights.pollsByGroup[f.group] = [poll]
            case "target":
                f.nights.eventsByGroup[f.group] = []
                f.nights.eventsByGroup[f.group] = [f.event]
            case "movie":
                let original = f.movies.backlogMovies
                f.movies.backlogMovies = []
                f.movies.backlogMovies = original
            case "suggested":
                var changed = f.event
                changed.suggestedMovie = nil
                f.nights.eventsByGroup[f.group] = [changed]
                f.nights.eventsByGroup[f.group] = [f.event]
            case "profile":
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            default:
                f.activate("completion-other")
                f.activate(f.group)
            }
            #expect(!movieRoute.isCurrent)
            let onlyMovieLinkWasRetired = kind == "movie" || kind == "suggested"
            #expect(eventRoute.isCurrent == onlyMovieLinkWasRetired)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
            #expect(snapshot.pollsByGroup[f.group] == [poll])
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func targetLinkWaitsForActualHostRemovalAndRepeatsItsAdmission() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let routeValue = MovieNightFilmPollLinkRoute(poll: poll, movies: f.movies,
                users: f.users, nights: f.nights, target: .event)
            let route = try #require(routeValue)
            let shell = AppShellState()
            shell.activate(context: route.context)
            let handoff = AppRatingHandoffCoordinator()
            let hostID = UUID()
            var dismissalRequested = false
            handoff.register(id: hostID, close: { true }, dismiss: { dismissalRequested = true })
            handoff.request({
                guard route.isCurrent else { return }
                shell.apply(.movieNight(route.eventID), context: route.context)
            }, admission: { route.isCurrent })
            try await dataSafetyEventually("Film target link waits for actual poll host removal.") { dismissalRequested }
            #expect(shell.clubPath.isEmpty)
            handoff.didDismiss(id: UUID())
            #expect(shell.clubPath.isEmpty)
            handoff.didDismiss(id: hostID)
            let destination = AppClubDestination.movieNight(AppMovieNightSelection(eventID: f.event.id,
                context: route.context))
            #expect(shell.clubPath == [destination])
        }
    }

    @Test func failedRatingCheckpointAndLaterProfileChangeCannotOpenOldTarget() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let routeValue = MovieNightFilmPollLinkRoute(poll: poll, movies: f.movies,
                users: f.users, nights: f.nights, target: .event)
            let route = try #require(routeValue)
            let shell = AppShellState()
            shell.activate(context: route.context)
            let handoff = AppRatingHandoffCoordinator()
            let ratingID = UUID()
            var checkpointCanFinish = false
            var dismissalRequested = false
            handoff.register(id: ratingID, close: { checkpointCanFinish }, dismiss: { dismissalRequested = true })
            handoff.request({
                guard route.isCurrent else { return }
                shell.apply(.movieNight(route.eventID), context: route.context)
            }, admission: { route.isCurrent })
            try await dataSafetyEventually("Film target link waits for the existing rating checkpoint.") { handoff.checkpointFailed }
            #expect(!dismissalRequested && shell.clubPath.isEmpty)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            checkpointCanFinish = true
            handoff.retry()
            try await dataSafetyEventually("Retired film link cannot survive the checkpoint retry.") { !handoff.hasPendingRequest }
            #expect(!dismissalRequested && shell.clubPath.isEmpty)
            #expect(handoff.activeSessionID == ratingID && !route.isCurrent)
        }
    }
}
