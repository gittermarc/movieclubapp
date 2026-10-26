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
        for _ in 0..<100 where clock.pendingSleepCount == 0 { await Task.yield() }
        #expect(clock.pendingSleepCount > 0)
        #expect(disk.writes == 0)

        clock.advance(by: 1)
        let completed = await Task.detached { disk.completed.wait(timeout: .now() + 2) == .success }.value
        #expect(completed)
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
        let entered = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(entered)
        guard entered else {
            disk.release.signal()
            try await writing.value
            return
        }
        var newer = old
        newer.revision = UUID()
        newer.content.comment = "Neu während des Schreibens"
        try store.stage(newer)
        let removed = try await store.remove(key: key, matchingRevision: old.revision)
        #expect(!removed)
        disk.release.signal()
        try await writing.value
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
        let entered = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(entered)
        guard entered else {
            disk.release.signal()
            _ = try await removing.value
            return
        }
        var newer = old
        newer.revision = UUID()
        newer.content.comment = "Neue Eingabe während Speichern-Abschluss"
        try store.stage(newer)
        disk.release.signal()
        let removed = try await removing.value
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
        let entered = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(entered)
        guard entered else {
            disk.release.signal()
            try await flushing.value
            return
        }
        let priorSleeps = clock.sleepCount
        for draft in newDrafts { try store.stage(draft) }
        for _ in 0..<100 where clock.sleepCount < priorSleeps + 2 { await Task.yield() }
        disk.release.signal()
        try await flushing.value
        for _ in 0..<100 where clock.pendingSleepCount < 2 { await Task.yield() }
        #expect(clock.pendingSleepCount == 2)
        // Two old snapshots may have been written by flush; drain their signals first.
        while disk.completed.wait(timeout: .now()) == .success {}
        clock.advance(by: 1)
        // Serial disk loading after both automatic write completions observes final data.
        let completed = await Task.detached { () -> Bool in
            guard disk.completed.wait(timeout: .now() + 2) == .success else { return false }
            return disk.completed.wait(timeout: .now() + 2) == .success
        }.value
        #expect(completed)
        let restarted = RatingDraftStore(rootURL: directory.url)
        for draft in newDrafts {
            let restored = try await restarted.load(key: draft.key)
            #expect(restored == draft)
        }
    }
}
