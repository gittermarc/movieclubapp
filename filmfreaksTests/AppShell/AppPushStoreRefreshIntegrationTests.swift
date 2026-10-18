import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPushStoreRefreshIntegrationTests {
    @Test(arguments: [false, true])
    func pushRefreshWaitsForActualMovieLoadThenFetchesTheCapturedActivation(switchGroup: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "push-a")
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        fixture.loader.holdMovies = true
        let existing = Task { await store.refreshFromCloud(force: true) }
        try await dataSafetyEventually("Existing movie refresh did not begin") {
            fixture.loader.requestedGroups.count == 1
        }
        if switchGroup {
            try fixture.persistence.saveMoviesImmediately([], groupId: "push-b")
            try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "push-b")
            store.activateGroup(id: "push-b", name: "B", refresh: false)
        }
        let context = store.ratingWriteContext
        let entered = TestEventCounter()
        var pushReturned = false
        let push = Task { @MainActor in
            entered.increment()
            await store.refreshFromCloud(force: true, waitForCurrentRefresh: true)
            pushReturned = true
        }
        try await entered.wait()
        // The waiting call reaches its suspension on this actor before the
        // observer resumes. It must neither return nor start a parallel fetch.
        #expect(!pushReturned)
        #expect(fixture.loader.requestedGroups == ["push-a"])
        fixture.loader.holdMovies = false
        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        await existing.value
        await push.value
        #expect(pushReturned)
        #expect(store.ratingWriteContext == context)
        #expect(fixture.loader.requestedGroups == ["push-a", switchGroup ? "push-b" : "push-a"])
        if switchGroup { #expect(fixture.loader.discardedGroups.contains("push-a")) }
    }

    @Test func ordinaryRefreshKeepsItsExistingNonWaitingContract() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "push-a")
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        fixture.loader.holdMovies = true
        let existing = Task { await store.refreshFromCloud(force: true) }
        try await dataSafetyEventually("Existing movie refresh did not begin") {
            fixture.loader.requestedGroups.count == 1
        }
        await store.refreshFromCloud(force: true)
        #expect(fixture.loader.requestedGroups.count == 1)
        fixture.loader.holdMovies = false
        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        await existing.value
    }
}
