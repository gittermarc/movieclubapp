import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionRefreshTests {
    @Test(arguments: [false, true])
    func inFlightCloudReplyCannotReplaceNewlyCommittedCompletion(competingCompletion: Bool) async throws {
        let reader = MovieNightReadGate()
        let fixture = try CompletionStoreFixture(cloudReader: reader)
        try await fixture.prepare()
        let beforeMovies = fixture.movies.movies
        let beforeFiles = try fixture.movieFileBytes()
        let context = fixture.movies.ratingWriteContext
        let refresh = Task { await fixture.nights.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        let session = fixture.session()
        let request = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        _ = try await session.commit(request)
        var remote = competingCompletion ? try CompletionTestData.completed(fixture.event) : fixture.event
        remote.updatedAt = fixture.event.updatedAt.addingTimeInterval(10_000)
        reader.finish(.success(.init(events: [remote], responses: [], activity: [], presets: [])))
        let result = await refresh.value
        if competingCompletion {
            if case .failed = result {} else { Issue.record("Ein konkurrierender Abschluss darf keinen Refresherfolg melden.") }
            #expect(fixture.nights.completionIssuesByEvent[fixture.event.id] != nil)
            #expect(fixture.nights.lastCloudSyncErrorByGroup[fixture.event.groupId] != nil)
        } else {
            #expect(result == .succeeded)
        }
        await fixture.nights.flushPendingPersistence()
        let loaded = try await fixture.local.loadConfirmed()
        #expect(fixture.nights.events(for: fixture.event.groupId).first?.completion == request.completion)
        #expect(loaded.eventsByGroup[fixture.event.groupId]?.first?.completion == request.completion)
        #expect(fixture.movies.movies == beforeMovies)
        #expect(try fixture.movieFileBytes() == beforeFiles)
        #expect(try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId).first?.event?.completion == request.completion)
        reader.releaseAll()
        await fixture.cleanup()
    }

    @Test func failedInitialReadDoesNotPublishSuccessfulEmptyStockOrOverwriteFile() async throws {
        let resources = DataSafetyResources(component: "completion-failed-start")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let url = await persistence.fileURLForTesting()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let corrupt = Data("{ broken snapshot".utf8)
        try corrupt.write(to: url)
        let store = MovieNightStore(useCloud: false, persistence: persistence, defaults: resources.defaults)
        await store.initialLoadTask?.value
        #expect(!store.isLoaded)
        #expect(store.localPersistenceError != nil)
        store.persist()
        await store.flushPendingPersistence()
        #expect(try Data(contentsOf: url) == corrupt)
        #expect(store.localPersistenceError != nil)
    }
}
