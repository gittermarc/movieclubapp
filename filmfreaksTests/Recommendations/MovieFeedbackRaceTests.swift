import Combine
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackRaceTests {
    @Test(arguments: [false, true])
    func heldMutationAndWaitingWindowLosePermissionOnRoundTrip(groupSwitch: Bool) async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let before = try await rig.loadedContext(store)
        let result = await store.hide(movieID: 11, context: before)
        let saved = try #require(result)
        rig.files.arm(.holdRead)
        let writing = Task { @MainActor in return await store.hide(movieID: 12, context: before) }
        var waiting: Task<Bool, Never>?
        let obsolete = try await rig.files.gate.whileHeld(operation: writing) {
            #expect(store.state.isWriting)
            #expect(store.entries == [saved])
            let started = TestEventCounter()
            waiting = Task { @MainActor in
                started.increment()
                return await store.undo(saved, context: before)
            }
            try await started.wait()
            if groupSwitch {
                rig.activate("kino-west")
                rig.activate(MovieTasteClubFixture.group)
            } else {
                rig.users.selectedUser = MovieTasteClubFixture.generous
                rig.users.selectedUser = MovieTasteClubFixture.strict
            }
            #expect(store.context == nil)
            #expect(store.state.snapshot == nil)
            #expect(store.entries.isEmpty)
        }
        let undo = await waiting?.value
        #expect(obsolete == nil)
        #expect(undo == false)
        let after = try await rig.loadedContext(store)
        #expect(after.scope == before.scope && after != before)
        #expect(store.entries == [saved])
        #expect(rig.files.writes.value == 1)
    }

    @Test func lateLoadNeverPublishesTheFirstProfilesEntriesToTheSecond() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        _ = await store.hide(movieID: 21, context: context)
        try #require(store.entries.count == 1)
        rig.files.arm(.holdRead)
        let reopened = rig.makeStore()
        let current = try #require(reopened.context)
        var snapshots: [MovieFeedbackSnapshot] = []
        let observation = reopened.$state.sink { state in
            if let snapshot = state.snapshot { snapshots.append(snapshot) }
        }
        defer { observation.cancel() }
        let loading = Task { @MainActor in await reopened.load(context: current) }
        try await rig.files.gate.whileHeld(operation: loading) {
            #expect(reopened.state.isLoading)
            rig.users.selectedUser = MovieTasteClubFixture.generous
            #expect(reopened.context == nil)
            #expect(reopened.entries.isEmpty)
        }
        let next = try await rig.loadedContext(reopened)
        _ = try await rig.loadedContext(store)
        #expect(next.scope.memberID == MovieTasteClubFixture.generous.id)
        #expect(!snapshots.isEmpty)
        #expect(snapshots.allSatisfy { $0.entries.isEmpty })
        #expect(reopened.entries.isEmpty)
    }

    @Test func alreadyWrittenEntryCanOnlyBeSeenAfterReturningToTheOriginalProfile() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let original = try await rig.loadedContext(store)
        let url = MovieFeedbackArchive(root: rig.resources.rootURL).url(for: original.scope)
        rig.files.arm(.holdAfterWrite)
        let saving = Task { @MainActor in return await store.hide(movieID: 31, context: original) }
        let reply = try await rig.files.gate.whileHeld(operation: saving) {
            #expect(FileManager.default.fileExists(atPath: url.path))
            #expect(rig.files.writes.value == 1)
            #expect(store.state.isWriting)
            #expect(store.entries.isEmpty)
            rig.users.selectedUser = MovieTasteClubFixture.generous
            #expect(store.state.snapshot == nil)
        }
        #expect(reply == nil)
        let other = try await rig.loadedContext(store)
        #expect(other.scope != original.scope && store.entries.isEmpty)
        #expect(store.state.snapshot?.exists == false)
        rig.users.selectedUser = MovieTasteClubFixture.strict
        let returned = try await rig.loadedContext(store)
        #expect(returned != original)
        #expect(store.entries.map(\.movieID) == [31])
    }
}
