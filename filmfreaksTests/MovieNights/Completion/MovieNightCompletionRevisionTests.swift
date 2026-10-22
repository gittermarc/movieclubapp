import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionRevisionTests {
    @Test(arguments: [false, true])
    func newerOrdinaryRevisionSurvivesDelayedSnapshotsAndRestart(includeSameCompletion: Bool) async throws {
        let resources = DataSafetyResources(component: "completion-snapshot-revision")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let event = CompletionTestData.event()
        var sibling = CompletionTestData.event()
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event, sibling]))
        let completion = CompletionTestData.completion(for: event)
        let confirmed = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())

        var newer = event
        newer.updatedAt = confirmed.updatedAt.addingTimeInterval(600)
        newer.proposedStart = event.proposedStart.addingTimeInterval(7_200)
        newer.note = "Neuere Terminnotiz nach dem Abschluss"
        newer.status = .cancelled
        if includeSameCompletion {
            let raw = try #require(confirmed.completionPayload?.cloudString)
            newer.completionPayload = .init(cloudString: "\n" + raw + "\n")
        }
        try await persistence.commitSnapshot(CompletionTestData.snapshot([newer, sibling]))
        var expected = newer
        expected.completionPayload = confirmed.completionPayload
        let afterNewer = try await persistence.loadConfirmed()
        #expect(afterNewer.eventsByGroup[event.groupId]?.first(where: { $0.id == event.id }) == expected)

        // Neither an older revision nor equal timestamps may roll back ordinary
        // fields. An unrelated event in the same snapshot must still be updated.
        sibling.note = "Unabhängige Änderung bleibt erhalten"
        sibling.updatedAt = newer.updatedAt.addingTimeInterval(10)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event, sibling]))
        var tied = event
        tied.updatedAt = newer.updatedAt
        try await persistence.commitSnapshot(CompletionTestData.snapshot([tied, sibling]))
        try await persistence.commitSnapshot(CompletionTestData.snapshot([sibling]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId]?.first(where: { $0.id == event.id }) == expected)
        #expect(loaded.eventsByGroup[event.groupId]?.contains(sibling) == true)
        #expect(loaded.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        let repeated = try await restarted.commitCompletion(completion, expectedEvent: event, permit: .init())
        #expect(repeated == expected)
    }

    @Test func delayedJournalSavesKeepCompletedRevisionThroughRestoreAndACK() async throws {
        let resources = DataSafetyResources(component: "completion-journal-revision")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let event = CompletionTestData.event()
        var completed = try CompletionTestData.completed(event)
        completed.updatedAt = CompletionTestData.date.addingTimeInterval(600)
        completed.note = "Bestätigte Terminversion"
        let original = try journal.recordEventSaveConfirmed(completed, groupId: event.groupId)
        let delayed = try journal.recordEventSaveConfirmed(event, groupId: event.groupId)
        #expect(delayed.event == completed)
        #expect(delayed.token != original.token)
        let restarted = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        try restarted.removeConfirmed(recordType: .event, recordId: event.id.uuidString,
            matchingToken: original.token, groupId: event.groupId)
        #expect(try restarted.entriesConfirmed(groupId: event.groupId) == [delayed])

        var newer = event
        newer.updatedAt = completed.updatedAt.addingTimeInterval(600)
        newer.note = "Neuere gewöhnliche Änderung ohne Abschlussfeld"
        newer.status = .cancelled
        let latest = try restarted.recordEventSaveConfirmed(newer, groupId: event.groupId)
        newer.completionPayload = completed.completionPayload
        #expect(latest.event == newer)
        try restarted.removeConfirmed(recordType: .event, recordId: event.id.uuidString,
            matchingToken: delayed.token, groupId: event.groupId)
        #expect(try restarted.entriesConfirmed(groupId: event.groupId) == [latest])
        let transport = CompletionBatchTransport()
        let probe = CompletionSyncProbe()
        let coordinator = probe.coordinator(transport: transport, journal: restarted)
        coordinator.restorePendingChangesFromJournal()
        #expect(try restarted.entriesConfirmed(groupId: event.groupId) == [latest])
        await coordinator.flushNow()
        #expect(probe.acknowledged == [newer])
        #expect(probe.succeeded == [event.groupId])
        #expect(probe.failed.isEmpty)
        #expect(try restarted.entriesConfirmed(groupId: event.groupId).isEmpty)
    }

    @Test func persistedCompletionRecoveryPreservesNewestWholeOrdinaryRevision() async throws {
        let resources = DataSafetyResources(component: "completion-recovery-revision")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let store = MovieNightStore(useCloud: false, persistence: persistence, defaults: resources.defaults)
        await store.initialLoadTask?.value
        let event = CompletionTestData.event()
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let completion = CompletionTestData.completion(for: event)
        let confirmed = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        let snapshot = try await persistence.loadConfirmed()
        store.eventsByGroup[event.groupId] = [event]
        try store.mergePersistedCompletions(snapshot, groupId: event.groupId)
        #expect(store.events(for: event.groupId) == [confirmed])

        var newer = event
        newer.updatedAt = confirmed.updatedAt.addingTimeInterval(600)
        newer.note = "Aktuellere Terminversion im Store"
        newer.status = .cancelled
        store.eventsByGroup[event.groupId] = [newer]
        try store.mergePersistedCompletions(snapshot, groupId: event.groupId)
        newer.completionPayload = confirmed.completionPayload
        #expect(store.events(for: event.groupId) == [newer])
        store.persist()
        await store.flushPendingPersistence()
        let loaded = try await persistence.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId] == [newer])
        #expect(loaded.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        #expect(store.localPersistenceError == nil)
    }

    @Test(arguments: [false, true])
    func olderCompetingCompletionCannotChangeSnapshotOrJournalBytes(reuseCompletionID: Bool) async throws {
        let resources = DataSafetyResources(component: "completion-older-conflict")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files.access)
        let event = CompletionTestData.event()
        let sibling = CompletionTestData.event()
        let completion = CompletionTestData.completion(for: event)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event, sibling]))
        let confirmed = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        let pending = try journal.recordEventSaveConfirmed(confirmed, groupId: event.groupId)
        let siblingPending = try journal.recordEventSaveConfirmed(sibling, groupId: sibling.groupId)
        let snapshotURL = await persistence.fileURLForTesting()
        let journalURL = GroupScopedStorage.movieNightCloudDirtyJournalURL(root: resources.rootURL, groupId: event.groupId)
        let snapshotBytes = try #require(files.bytes(snapshotURL))
        let journalBytes = try #require(files.bytes(journalURL))
        var competing = event
        competing.note = "Konkurrierende Felder dürfen nicht übernommen werden"
        competing.completionPayload = try MovieNightCompletionPayload(MovieNightCompletion(
            completionID: reuseCompletionID ? completion.completionID : UUID(), eventID: event.id,
            groupID: event.groupId, completedAt: completion.completedAt, actorUserID: CompletionTestData.actor,
            watchedDate: completion.watchedDate, location: "Anderer Ort"))
        await #expect(throws: MovieNightCompletionError.conflict) {
            try await persistence.commitSnapshot(CompletionTestData.snapshot([competing, sibling]))
        }
        #expect(throws: MovieNightCompletionError.conflict) {
            try journal.recordEventSaveConfirmed(competing, groupId: event.groupId)
        }
        #expect(files.bytes(snapshotURL) == snapshotBytes)
        #expect(files.bytes(journalURL) == journalBytes)
        #expect(Set(try journal.entriesConfirmed(groupId: event.groupId).map(\.token)) == Set([pending.token, siblingPending.token]))
    }
}
