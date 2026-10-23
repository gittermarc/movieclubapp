import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightRatingRouteTests {
    @Test func aRouteUsesTheExactCurrentWatchedUUIDAndActivationWithoutSaving() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        await form.confirm()
        let event = try #require(f.nights.events(for: f.group).first)
        let before = f.movies.movies
        let route = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        #expect(route.isCurrent)
        #expect(route.request.movieId == f.backlog.id)
        #expect(route.request.writeContext == f.movies.ratingWriteContext)
        #expect(route.request.entry == .ownRating)
        #expect(f.movies.movies == before)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test(arguments: ["profile", "group", "removed", "backlog", "reinserted"])
    func delayedRatingRoutesCannotReacquireRetiredTargets(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        _ = await f.coordinator.complete(try f.request())
        let event = try #require(f.nights.events(for: f.group).first)
        let route = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        switch kind {
        case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
        case "group": f.activate("completion-other"); f.activate(f.group)
        case "removed": f.movies.movies.removeAll { $0.id == f.backlog.id }
        case "reinserted":
            let movie = try #require(f.movies.movies.first { $0.id == f.backlog.id })
            f.movies.movies.removeAll { $0.id == movie.id }
            f.movies.movies.append(movie)
        default:
            let movie = try #require(f.movies.movies.first { $0.id == f.backlog.id })
            f.movies.movies.removeAll { $0.id == movie.id }
            f.movies.backlogMovies.append(movie)
        }
        #expect(!route.isCurrent)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func withoutMovieAndMissingActualMovieNeverProduceAnEditorRoute() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        _ = await f.coordinator.complete(try f.request(withoutMovie: true))
        let event = try #require(f.nights.events(for: f.group).first)
        #expect(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights) == nil)
        await f.cleanup()
    }

    @Test func absentProfileLeavesTheExistingRatingHostResponsibleForSelection() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        _ = await f.coordinator.complete(try f.request())
        f.users.selectedUser = nil
        let event = try #require(f.nights.events(for: f.group).first)
        let route = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        #expect(route.isCurrent && route.request.entry == .ownRating)
        #expect(f.users.selectedUser == nil)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func initiallyMismatchedMemberGroupHasNoPresentationRights() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        _ = await f.coordinator.complete(try f.request())
        let event = try #require(f.nights.events(for: f.group).first)
        f.users.currentGroupId = "completion-other"
        let identity = MovieNightPresentationIdentity(movies: f.movies, users: f.users, nights: f.nights)
        #expect(!identity.isCurrent)
        #expect(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights) == nil)
        f.users.currentGroupId = f.group
        #expect(!identity.isCurrent)
        let fresh = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        #expect(fresh.isCurrent)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }
}
