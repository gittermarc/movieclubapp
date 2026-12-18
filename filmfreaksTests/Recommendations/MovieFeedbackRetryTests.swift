import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackRetryTests {
    @Test func unreadableDataDoesNotBecomeAnEmptySuccessOrOverwriteThePreviousList() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let saved = await store.hide(movieID: 31, context: context)
        let existing = try #require(saved)
        let url = MovieFeedbackArchive(root: rig.resources.rootURL).url(for: context.scope)
        let original = try Data(contentsOf: url)
        rig.files.arm(.failRead)
        await store.load(context: context)
        #expect(store.state.error == .unavailable)
        #expect(store.entries == [existing])
        #expect(!store.state.isLoading)
        await store.retry(context: context)
        #expect(store.state.error == nil)
        #expect(store.entries == [existing])

        rig.files.arm(.failRead)
        let failed = await store.hide(movieID: 32, context: context)
        #expect(failed == nil)
        #expect(store.entries == [existing])
        #expect(store.state.error == .unavailable)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == original)
        #expect(rig.files.writes.value == 1)
        await store.retry(context: context)
        #expect(store.state.error == nil)
        #expect(store.entries.map(\.movieID).sorted() == [31, 32])
    }

    @Test func failedHideAndUndoOnlyPublishTheirConfirmedResultsOnRetry() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        rig.files.arm(.failWrite)
        let failed = await store.hide(movieID: 41, title: "Licht", context: context)
        #expect(failed == nil)
        #expect(store.state.error == .unconfirmed)
        #expect(store.state.snapshot?.exists == false)
        #expect(!store.state.isWriting)
        await store.retry(context: context)
        let hidden = try #require(store.entries.first)
        #expect(hidden.movieID == 41 && hidden.title == "Licht")
        #expect(store.state.error == nil)

        rig.files.arm(.failWrite)
        let removed = await store.undo(hidden, context: context)
        #expect(!removed)
        #expect(store.entries == [hidden])
        #expect(store.state.error == .unconfirmed)
        await store.retry(context: context)
        #expect(store.state.error == nil)
        #expect(store.state.snapshot == MovieFeedbackSnapshot(entries: [], exists: true))
        #expect(rig.files.writes.value == 2)
    }

    @Test func uncertainWriteIsResolvedByReadbackAndRetryDoesNotDuplicateOnDisk() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        rig.files.arm(.failAfterWrite)
        let response = await store.hide(movieID: 51, context: context)
        let confirmed = try #require(response)
        #expect(store.state.error == nil)
        #expect(store.entries == [confirmed])
        rig.files.arm(.failReadback)
        let unknown = await store.hide(movieID: 52, context: context)
        #expect(unknown == nil)
        #expect(store.state.error == .unconfirmed)
        #expect(store.entries == [confirmed])
        let reader = rig.makeStore()
        _ = try await rig.loadedContext(reader)
        #expect(reader.entries.map(\.movieID).sorted() == [51, 52])
        await store.retry(context: context)
        #expect(store.state.error == nil)
        #expect(store.entries == reader.entries)
        #expect(rig.files.writes.value == 2)
    }

    @Test func retryCannotUndoAReplacementOrLoseAnIndependentChange() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let response = await store.hide(movieID: 61, context: context)
        let original = try #require(response)
        rig.files.arm(.failWrite)
        let failed = await store.undo(original, context: context)
        #expect(!failed)
        let reopened = rig.makeStore()
        let other = try await rig.loadedContext(reopened)
        let removed = await reopened.undo(original, context: other)
        try #require(removed)
        let replacement = await reopened.hide(movieID: 61, context: other)
        let current = try #require(replacement)
        #expect(current.changeID != original.changeID)
        _ = await reopened.hide(movieID: 62, context: other)
        await store.retry(context: context)
        #expect(store.state.error == .staleUndo)
        let next = await store.hide(movieID: 63, context: context)
        #expect(next != nil)
        #expect(store.entries.contains(current))
        #expect(store.entries.map(\.movieID).sorted() == [61, 62, 63])
        _ = try await rig.loadedContext(reopened)
        #expect(reopened.entries == store.entries)
    }
}
