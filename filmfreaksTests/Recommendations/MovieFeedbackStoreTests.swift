import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackStoreTests {
    @Test func missingFirstLaunchAndLastUndoSurviveOpeningIndependentOwners() async throws {
        let rig = try MovieFeedbackTestRig(groupID: nil)
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let url = MovieFeedbackArchive(root: rig.resources.rootURL).url(for: context.scope)
        #expect(store.state.snapshot?.exists == false)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        let revision = store.state.revision
        let result = await store.hide(movieID: 47, title: "Lichtspiel", year: 2016, context: context)
        let hidden = try #require(result)
        #expect(hidden.movieID == 47 && hidden.title == "Lichtspiel" && hidden.year == 2016)
        #expect(store.entries == [hidden])
        #expect(store.state.revision != revision)
        #expect(FileManager.default.fileExists(atPath: url.path))

        let reader = MovieFeedbackStore(movies: rig.movies, users: rig.users,
                                        disk: MovieFeedbackDisk(root: rig.resources.rootURL))
        let current = try await rig.loadedContext(reader)
        let reopened = try #require(reader.entries.first)
        #expect(reader.entries == [hidden])
        let undone = await reader.undo(reopened, context: current)
        #expect(undone)
        #expect(reader.entries.isEmpty)
        let third = MovieFeedbackStore(movies: rig.movies, users: rig.users,
                                       disk: MovieFeedbackDisk(root: rig.resources.rootURL))
        _ = try await rig.loadedContext(third)
        #expect(third.state.snapshot == MovieFeedbackSnapshot(entries: [], exists: true))
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func onlyTheCurrentChangeCanUndoTheSameFilm() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let first = await store.hide(movieID: 11, context: context)
        let old = try #require(first)
        let duplicate = await store.hide(movieID: 11, context: context)
        #expect(duplicate == old)
        #expect(rig.files.writes.value == 1)
        let removed = await store.undo(old, context: context)
        try #require(removed)
        let next = await store.hide(movieID: 11, context: context)
        let current = try #require(next)
        #expect(current.changeID != old.changeID)
        let stale = await store.undo(old, context: context)
        #expect(!stale)
        #expect(store.state.error == .staleUndo)
        #expect(store.entries == [current])
        await store.retry(context: context)
        #expect(store.state.error == nil)
        #expect(store.entries == [current])
        #expect(rig.files.writes.value == 3)
    }

    @Test func twoWindowsKeepBothChangesAndCoalesceDuplicateHides() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let firstWindow = try await rig.loadedContext(store)
        let secondWindow = try #require(store.context)
        rig.files.arm(.holdAfterWrite)
        let writing = Task { @MainActor in return await store.hide(movieID: 15, context: firstWindow) }
        var pending: [Task<MovieFeedbackEntry?, Never>] = []
        let first = try await rig.files.gate.whileHeld(operation: writing) {
            #expect(store.state.isWriting)
            #expect(store.entries.isEmpty)
            let started = TestEventCounter()
            for id in [16, 15, 17] {
                pending.append(Task { @MainActor in
                    started.increment()
                    return await store.hide(movieID: id, context: secondWindow)
                })
            }
            try await started.wait(for: 3)
            #expect(rig.files.writes.value == 1)
        }
        var results: [MovieFeedbackEntry?] = []
        for task in pending { results.append(await task.value) }
        let accepted = results.compactMap { $0?.movieID }
        #expect(accepted == [16, 15, 17])
        #expect(results[1] == first)
        #expect(store.entries.map(\.movieID).sorted() == [15, 16, 17])
        #expect(rig.files.writes.value == 3)
        #expect(!store.state.isWriting && store.state.error == nil)
        let reopened = rig.makeStore()
        _ = try await rig.loadedContext(reopened)
        #expect(reopened.entries == store.entries)
    }

    @Test(arguments: [-1, 0])
    func invalidMovieIDsNeverCreateAFile(_ id: Int) async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let result = await store.hide(movieID: id, context: context)
        #expect(result == nil)
        #expect(store.state.error == .invalidEntry)
        #expect(rig.files.writes.value == 0)
        #expect(store.entries.isEmpty)
    }
}
