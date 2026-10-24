import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CompletionWorkflowFixture {
    func editForm(event: MovieNightEvent? = nil) throws -> MovieNightEditFormModel {
        let current = try event ?? currentPlanningEvent()
        return try MovieNightEditFormModel(event: current, movies: movies, users: users,
            nights: nights, completion: coordinator, authority: { self.planningAuthority() }, now: { self.control.instant })
    }

    func seedEditEvent(_ value: MovieNightEvent) async throws {
        nights.eventsByGroup[group] = [value]
        nights.persist()
        await nights.flushPendingPersistence()
        let stored = try await local.loadConfirmed()
        #expect(stored.eventsByGroup[group]?.first == value)
    }
}

@MainActor
func withMovieNightEditFixture(cloudQueues: Bool = false,
    _ body: (CompletionWorkflowFixture) async throws -> Void) async throws {
    let fixture = try CompletionWorkflowFixture(cloudQueues: cloudQueues, watchedDate: nil)
    do {
        try await fixture.seed()
        try await body(fixture)
        await fixture.cleanup()
    } catch {
        await fixture.cleanup()
        throw error
    }
}
