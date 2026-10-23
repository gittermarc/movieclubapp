import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationWindowTests {
    @Test func twoWindowsKeepIndependentRunsAndGlobalNavigationWaitsForBothRealDismissals() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let second = MovieRatingContinuationModel()
        let secondHandoff = AppRatingHandoffCoordinator()
        defer { second.stop(); secondHandoff.cancelPending() }
        second.bind(movieStore: f.movies, userStore: f.users, handoff: secondHandoff,
                    contextProvider: { f.context })
        let registry = AppWindowRatingHandoffs()
        let firstWindow = UUID(), secondWindow = UUID()
        registry.register(windowID: firstWindow, coordinator: f.handoff)
        registry.register(windowID: secondWindow, coordinator: secondHandoff)
        defer { registry.unregister(windowID: firstWindow); registry.unregister(windowID: secondWindow) }
        let first = await f.makeSession()
        f.register(first)
        let secondRequest = MovieRatingFlowRequest(movieId: f.initialMovies[1].id,
            writeContext: f.movies.ratingWriteContext, entry: .ownRating)
        let other = MovieRatingFlowSession(request: secondRequest, draftStore: f.drafts)
        await other.activate(movieStore: f.movies, userStore: f.users)
        var secondDismissals = 0
        #expect(secondHandoff.register(id: secondRequest.id, close: { await other.checkpointForNavigation() },
            dismiss: { secondDismissals += 1 }))
        first.editor.editComment("Fenster eins")
        other.editor.editComment("Fenster zwei bleibt Entwurf")
        #expect(second.start(context: f.context, first: secondRequest) != nil)
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(first) }
        var global = 0
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            #expect(f.model.run?.id != second.run?.id)
            registry.request { global += 1 }
            #expect(f.model.run == nil && second.run == nil)
        }
        try await dataSafetyEventually("Both windows must finish their existing checkpoints") {
            f.dismissals.count == 1 && secondDismissals == 1
        }
        #expect(global == 0)
        #expect(f.nextRequests.isEmpty)
        f.didDismiss(first)
        #expect(global == 0)
        other.didDisappear()
        second.hostDidDisappear(secondRequest)
        secondHandoff.didDismiss(id: secondRequest.id)
        #expect(global == 1)
        #expect(f.journal.writes.count == 1)
        #expect(other.editor.hasDraft)
        #expect(f.movies.movies[1].ratings.isEmpty)
        let key = try #require(other.editor.context?.key)
        let restored = RatingDraftStore(rootURL: f.resources.rootURL.appendingPathComponent("drafts"),
            timing: f.clock, debounce: 600)
        #expect(try await restored.load(key: key)?.content.comment == "Fenster zwei bleibt Entwurf")
        #expect(f.transport.sent.isEmpty)
    }
}
