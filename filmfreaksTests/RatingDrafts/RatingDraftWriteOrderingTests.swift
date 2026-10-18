import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftWriteOrderingTests {
    @Test func controlledDebounceCoalescesTypingIntoLatestRawSnapshot() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let clock = RatingCoordinatorTestClock()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, timing: clock, debounce: 0.3)
        let key = RatingDraftStorageTestFixtures.key()
        _ = try await store.load(key: key)
        let first = RatingDraftStorageTestFixtures.draft(key: key, comment: "Erst")
        var latest = first
        latest.revision = UUID()
        latest.content.comment = "Erster Absatz\n\nZweiter Absatz  "
        try store.stage(first)
        try store.stage(latest)
        try await dataSafetyEventually("Draft debounce did not register its controlled sleep") {
            clock.pendingSleepCount > 0
        }
        #expect(clock.pendingSleepCount > 0)
        #expect(disk.writes == 0)

        clock.advance(by: 1)
        try await disk.completedWrites.wait()
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == latest)
        #expect(disk.writes == 1)
    }

    @Test func oldWriteCompletionDoesNotClearNewerEditOrAllowOldAcknowledgement() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await store.load(key: key)
        let old = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(old)
        disk.pauseNextWrite = true
        let writing = Task { try await store.flush(key: key) }
        var newer = old
        newer.revision = UUID()
        newer.content.comment = "Neu während des Schreibens"
        try await disk.operationGate.whileHeld(operation: writing) {
            try store.stage(newer)
            let removed = try await store.remove(key: key, matchingRevision: old.revision)
            #expect(!removed)
        }
        #expect(store.latestDraft(key: key) == newer)
        try await store.flush(key: key)
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == newer)
    }

    @Test func editDuringRemovalSurvivesLateRemovalCompletion() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await store.load(key: key)
        let old = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(old)
        try await store.flush()
        disk.pauseNextRemove = true
        let removing = Task { try await store.remove(key: key, matchingRevision: old.revision) }
        var newer = old
        newer.revision = UUID()
        newer.content.comment = "Neue Eingabe während Speichern-Abschluss"
        let removed = try await disk.operationGate.whileHeld(operation: removing) {
            try store.stage(newer)
        }
        #expect(!removed)
        #expect(store.latestDraft(key: key) == newer)
        try await store.flush()
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == newer)
    }

    @Test func capturedFlushDoesNotCancelLaterEditsForOtherKeys() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let clock = RatingCoordinatorTestClock()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, timing: clock, debounce: 0.3)
        let keys = [RatingDraftStorageTestFixtures.key(), RatingDraftStorageTestFixtures.key()]
        var newDrafts: [RatingDraft] = []
        for key in keys {
            _ = try await store.load(key: key)
            let old = RatingDraftStorageTestFixtures.draft(key: key)
            try store.stage(old)
            var new = old
            new.revision = UUID()
            new.content.comment = "Neuester Stand"
            newDrafts.append(new)
        }
        disk.pauseNextWrite = true
        let flushing = Task { try await store.flush() }
        try await disk.operationGate.whileHeld(operation: flushing) {
            let priorSleeps = clock.sleepCount
            for draft in newDrafts { try store.stage(draft) }
            try await dataSafetyEventually("New draft revisions did not register both debounces") {
                clock.sleepCount >= priorSleeps + 2
            }
        }
        try await dataSafetyEventually("Completing the captured flush cancelled a newer debounce") {
            clock.pendingSleepCount == 2
        }
        #expect(clock.pendingSleepCount == 2)
        let capturedWriteCount = disk.completedWrites.value
        clock.advance(by: 1)
        // Serial disk loading after both automatic write completions observes final data.
        try await disk.completedWrites.wait(for: capturedWriteCount + 2)
        let restarted = RatingDraftStore(rootURL: directory.url)
        for draft in newDrafts {
            let restored = try await restarted.load(key: draft.key)
            #expect(restored == draft)
        }
    }
}
