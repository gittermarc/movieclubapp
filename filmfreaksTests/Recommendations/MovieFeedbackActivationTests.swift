import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackActivationTests {
    @Test func sameNameMemberRemovalAndDuplicateIdentityRetireActionsImmediately() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let original = try await rig.loadedContext(store)
        let saved = await store.hide(movieID: 71, context: original)
        let hidden = try #require(saved)
        let first = MovieTasteClubFixture.strict
        var sameName = MovieTasteClubFixture.generous
        sameName.name = first.name
        rig.users.users = [first, sameName]
        rig.users.selectedUser = sameName
        #expect(store.context == nil)
        #expect(store.state.snapshot == nil)
        let other = try await rig.loadedContext(store)
        #expect(other.scope.memberID == sameName.id)
        #expect(store.entries.isEmpty)
        let denied = await store.undo(hidden, context: original)
        #expect(!denied)

        rig.users.selectedUser = first
        let returned = try await rig.loadedContext(store)
        #expect(store.entries == [hidden])
        rig.users.users = [sameName]
        #expect(store.entries.isEmpty)
        rig.users.users = [first, sameName]
        #expect(store.context == nil)
        let restored = try await rig.loadedContext(store)
        #expect(restored.scope == returned.scope && restored != returned)
        let stale = await store.hide(movieID: 72, context: returned)
        #expect(stale == nil)
        rig.users.users = [first, first, sameName]
        #expect(store.entries.isEmpty)
        let ambiguous = await store.hide(movieID: 73, context: restored)
        #expect(ambiguous == nil)
        rig.users.users = [first, sameName]
        _ = try await rig.loadedContext(store)
        #expect(store.entries == [hidden])
        #expect(rig.files.writes.value == 1)
    }

    @Test func wrongUserGroupOrMissingMovieActivationRejectsOldCallbacks() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let before = try await rig.loadedContext(store)
        rig.users.currentGroupId = "kino-west"
        let foreign = await store.hide(movieID: 81, context: before)
        #expect(foreign == nil)
        #expect(store.context == nil)
        rig.users.currentGroupId = rig.movies.currentGroupId
        let matching = try await rig.loadedContext(store)
        #expect(matching != before)
        rig.movies.ratingGroupActivationID = UUID()
        let stale = await store.hide(movieID: 82, context: matching)
        #expect(stale == nil)
        #expect(store.context == nil)
        rig.users.activate(context: rig.movies.ratingWriteContext)
        let active = try await rig.loadedContext(store)
        #expect(active.scope == before.scope && active != matching)
        rig.users.selectedUser = nil
        let noProfile = await store.hide(movieID: 83, context: active)
        #expect(noProfile == nil)
        #expect(store.state.snapshot == nil)
        #expect(rig.files.writes.value == 0)
    }

    @Test func retryFromAPreviousActivationCannotCreateAnEntryAfterProfileRoundTrip() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let before = try await rig.loadedContext(store)
        rig.files.arm(.failWrite)
        _ = await store.hide(movieID: 91, context: before)
        #expect(store.state.error == .unconfirmed)
        rig.users.selectedUser = MovieTasteClubFixture.generous
        rig.users.selectedUser = MovieTasteClubFixture.strict
        #expect(store.state.error == nil)
        let after = try await rig.loadedContext(store)
        #expect(after != before && after.scope == before.scope)
        await store.retry(context: before)
        await store.retry(context: after)
        #expect(store.entries.isEmpty)
        #expect(rig.files.writes.value == 0)
    }
}
