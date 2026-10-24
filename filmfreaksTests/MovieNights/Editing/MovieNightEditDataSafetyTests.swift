import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditDataSafetyTests {
    @Test func realEditorCommitPreservesMovieFilesUnknownDatesDraftAndBothExistingOutboxes() async throws {
        let f = try CompletionStoreFixture()
        do {
            try await f.prepare()
            let protected = try await CompletionProtectedData.prepare(f)
            let control = CompletionWorkflowControl()
            let form = try MovieNightEditFormModel(event: f.event, movies: f.movies, users: f.users, nights: f.nights,
                authority: {
                    MovieNightPlanningAuthority(movies: f.movies, users: f.users, nights: f.nights,
                        authorization: { _ in control.currentAuthorization() }, verify: { _ in try await control.verify() })
                }, now: { control.instant })
            let files = try f.movieFileBytes()
            let watched = f.movies.movies
            let backlog = f.movies.backlogMovies
            form.edit { $0.start = f.event.proposedStart.addingTimeInterval(3_600); $0.note = "Bearbeitet" }
            _ = await form.save()
            #expect(form.isComplete)
            #expect(f.movies.movies == watched && f.movies.backlogMovies == backlog)
            #expect(f.movies.movies.contains { $0.watchedDate == nil })
            let after = try f.movieFileBytes()
            #expect(after == files)
            try await protected.verify(f)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }
}
