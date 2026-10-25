import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingDataSafetyTests {
    @Test func explicitPlanningAndReleasePreserveMovieFilesUnknownDatesDraftsAndExistingOutboxes() async throws {
        let fixture = try CompletionStoreFixture()
        do {
            try await fixture.prepare()
            let protected = try await CompletionProtectedData.prepare(fixture)
            let control = CompletionWorkflowControl()
            let authority = {
                MovieNightPlanningAuthority(movies: fixture.movies, users: fixture.users, nights: fixture.nights,
                    authorization: { _ in control.currentAuthorization() },
                    verify: { _ in try await control.verify() })
            }
            let watched = fixture.movies.movies
            let backlog = fixture.movies.backlogMovies
            let movieFiles = try fixture.movieFileBytes()
            let establish = SchedulingTestSupport.command(fixture.event)
            let first = await fixture.nights.establish(establish, authority: authority())
            let expectedFirst: MovieNightPlanningOutcome = .acceptedPendingSync(establish.operationID)
            #expect(first == expectedFirst)
            let currentEvents = fixture.nights.events(for: fixture.event.groupId)
            let current = try #require(currentEvents.first)
            let automatic = fixture.nights.automaticStatusAfterRelease(for: current,
                members: Set(fixture.users.users.map(\.id)))
            let release = SchedulingTestSupport.command(current, action: .release(automaticStatus: automatic))
            let second = await fixture.nights.release(release, authority: authority())
            let expectedSecond: MovieNightPlanningOutcome = .acceptedPendingSync(release.operationID)
            #expect(second == expectedSecond)
            #expect(fixture.movies.movies == watched)
            #expect(fixture.movies.backlogMovies == backlog)
            let retainsUnknownWatchedDate = fixture.movies.movies.contains { $0.watchedDate == nil }
            #expect(retainsUnknownWatchedDate)
            let filesAfter = try fixture.movieFileBytes()
            #expect(filesAfter == movieFiles)
            try await protected.verify(fixture)
            await fixture.cleanup()
        } catch {
            await fixture.cleanup()
            throw error
        }
    }
}
