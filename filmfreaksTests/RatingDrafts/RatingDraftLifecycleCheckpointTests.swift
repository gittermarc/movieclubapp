import Foundation
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct RatingDraftLifecycleCheckpointTests {
    @Test func isolatedCheckpointNeverBeginsAPlatformBackgroundTask() {
        let backgroundTasks = RatingDraftBackgroundTaskSpy()
        let lease = RatingDraftBackgroundLease(allowsBackgroundTasks: false, backend: backgroundTasks)
        lease.end()

        #expect(backgroundTasks.beginCount == 0)
        #expect(backgroundTasks.ended.isEmpty)
        #expect(!DataSafetyRuntime.allowsLiveServices)
    }

    @Test func liveLeaseEndsExactlyOnceAfterRepeatedCompletion() {
        let backgroundTasks = RatingDraftBackgroundTaskSpy()
        let lease = RatingDraftBackgroundLease(allowsBackgroundTasks: true, backend: backgroundTasks)
        lease.end()
        lease.end()
        backgroundTasks.expire()

        #expect(backgroundTasks.beginCount == 1)
        #expect(backgroundTasks.ended == [backgroundTasks.identifier])
    }

    @Test func expirationReleasesTheLeaseBeforeALateCheckpointCompletion() {
        let backgroundTasks = RatingDraftBackgroundTaskSpy()
        let lease = RatingDraftBackgroundLease(allowsBackgroundTasks: true, backend: backgroundTasks)
        backgroundTasks.expire()
        backgroundTasks.expire()
        lease.end()

        #expect(backgroundTasks.ended == [backgroundTasks.identifier])
    }

    @Test func expirationDuringAcquisitionStillEndsExactlyOnce() {
        let backgroundTasks = RatingDraftBackgroundTaskSpy()
        backgroundTasks.expiresDuringBegin = true
        let lease = RatingDraftBackgroundLease(allowsBackgroundTasks: true, backend: backgroundTasks)
        lease.end()

        #expect(backgroundTasks.ended == [backgroundTasks.identifier])
    }

    @Test func anInvalidBackgroundTaskIdentifierIsNeverEnded() {
        let backgroundTasks = RatingDraftBackgroundTaskSpy(identifier: .invalid)
        let lease = RatingDraftBackgroundLease(allowsBackgroundTasks: true, backend: backgroundTasks)
        lease.end()
        backgroundTasks.expire()

        #expect(backgroundTasks.beginCount == 1)
        #expect(backgroundTasks.ended.isEmpty)
    }

    @Test func explicitIsolatedCheckpointPersistsRawInputBeforeReturning() async throws {
        let fixture = try RatingDraftLifecycleFixture()
        await fixture.activate()
        fixture.editor.editComment("  Erster Absatz.\n\nZweiter Absatz.  ")

        let completed = await RatingDraftLifecycleCheckpoint.flush(fixture.editor)
        let restarted = RatingDraftStore(rootURL: fixture.directory.url)
        let retained = try await restarted.load(key: fixture.context.key)

        #expect(completed)
        #expect(retained?.content.comment == "  Erster Absatz.\n\nZweiter Absatz.  ")
    }

    @Test func scheduledIsolatedCheckpointStillFinishesTheDiskWrite() async throws {
        let fixture = try RatingDraftLifecycleFixture()
        await fixture.activate()
        fixture.editor.editComment("Nach dem Schließen gesichert")

        let checkpoint = RatingDraftLifecycleCheckpoint.schedule(fixture.editor)
        await checkpoint.value
        let restarted = RatingDraftStore(rootURL: fixture.directory.url)
        let retained = try await restarted.load(key: fixture.context.key)

        #expect(retained?.content.comment == "Nach dem Schließen gesichert")
    }

    @Test func failedIsolatedCheckpointRetainsInputAndCanBeRetried() async throws {
        let access = RatingDraftTestFileAccess()
        let fixture = try RatingDraftLifecycleFixture(fileAccess: access)
        await fixture.activate()
        fixture.editor.editComment("Bei Schreibfehler weiterhin vorhanden")
        access.failWrites = true

        let failed = await RatingDraftLifecycleCheckpoint.flush(fixture.editor)
        #expect(!failed)
        #expect(fixture.editor.hasPendingChanges)
        #expect(fixture.editor.errorMessage != nil)

        access.failWrites = false
        let retried = await RatingDraftLifecycleCheckpoint.flush(fixture.editor)
        let restarted = RatingDraftStore(rootURL: fixture.directory.url)
        let retained = try await restarted.load(key: fixture.context.key)
        #expect(retried)
        #expect(retained?.content.comment == "Bei Schreibfehler weiterhin vorhanden")
    }
}

@MainActor
private final class RatingDraftBackgroundTaskSpy: RatingDraftBackgroundTaskManaging {
    let identifier: UIBackgroundTaskIdentifier
    var expiresDuringBegin = false
    private(set) var beginCount = 0
    private(set) var ended: [UIBackgroundTaskIdentifier] = []
    private var expiration: (@MainActor @Sendable () -> Void)?

    init(identifier: UIBackgroundTaskIdentifier = UIBackgroundTaskIdentifier(rawValue: 42)) {
        self.identifier = identifier
    }

    func begin(expiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier {
        beginCount += 1
        self.expiration = expiration
        if expiresDuringBegin { expiration() }
        return identifier
    }

    func end(_ identifier: UIBackgroundTaskIdentifier) { ended.append(identifier) }
    func expire() { expiration?() }
}

@MainActor
private struct RatingDraftLifecycleFixture {
    let directory: TemporaryDirectory
    let editor: RatingDraftEditor
    let context: RatingDraftEditorContext

    init(fileAccess: (any RatingDraftFileAccess)? = nil) throws {
        directory = try TemporaryDirectory()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: fileAccess, debounce: 600)
        editor = RatingDraftEditor(store: store)
        context = RatingDraftEditorContext(
            key: RatingDraftKey(groupId: "checkpoint-fixture", movieId: UUID(), reviewerId: UUID()),
            writeContext: MovieRatingWriteContext(groupId: "checkpoint-fixture", activationID: UUID()),
            reviewerName: "Testmitglied"
        )
    }

    func activate() async {
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
    }
}
