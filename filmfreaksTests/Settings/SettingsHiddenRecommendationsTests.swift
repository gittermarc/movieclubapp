import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SettingsHiddenRecommendationsTests {
    @Test func unreadableOnRestartIsDistinctFromAnEmptyListAndReloadIsReadOnly() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let first = rig.makeStore()
        let context = try await rig.loadedContext(first)
        let saved = await first.hide(movieID: 951001, title: "  Blaue Stunde ", year: 2020, context: context)
        let film = try #require(saved)
        let unnamed = await first.hide(movieID: 951002, title: "   ", year: -1, context: context)
        let other = try #require(unnamed)

        rig.files.arm(.failRead)
        let reopened = rig.makeStore()
        try await dataSafetyEventually("Die lokale Datei ist beim Start gesperrt") {
            reopened.state.error == .unavailable
        }
        let unreadable = try #require(SettingsHiddenRecommendations(reopened))
        #expect(unreadable.state.snapshot == nil)
        #expect(!unreadable.canRestore)
        await unreadable.reload(in: reopened)
        let loaded = try #require(SettingsHiddenRecommendations(reopened))
        #expect(loaded.state.snapshot?.entries == [film, other])
        #expect(SettingsHiddenRecommendations.title(for: film) == "Blaue Stunde")
        #expect(film.year == 2020)
        #expect(SettingsHiddenRecommendations.title(for: other) == "Film mit TMDb-ID 951002")
        #expect(other.year == nil)

        // A different window tried to hide a third title. Reload must never replay it.
        rig.files.arm(.failWrite)
        let failed = await reopened.hide(movieID: 951003, context: loaded.context)
        #expect(failed == nil)
        let failedWindow = try #require(SettingsHiddenRecommendations(reopened))
        await failedWindow.reload(in: reopened)
        #expect(reopened.entries == [film, other])
        #expect(rig.files.writes.value == 2)
    }

    @Test func onlyTheFailedRowOffersRetryAndOnlyOneEntryIsRestored() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let first = await store.hide(movieID: 951001, context: context)
        let second = await store.hide(movieID: 951002, context: context)
        let film = try #require(first)
        let other = try #require(second)
        let list = try #require(SettingsHiddenRecommendations(store))
        rig.files.arm(.failWrite)
        let retry = await list.restore(film, in: store)
        let failed = try #require(SettingsHiddenRecommendations(store))
        #expect(failed.state.snapshot?.entries == [film, other])
        #expect(failed.state.error == .unconfirmed)
        #expect(failed.isRetry(retry, for: film))
        #expect(!failed.isRetry(retry, for: other))
        _ = await failed.restore(film, in: store)
        let remaining = try #require(SettingsHiddenRecommendations(store))
        #expect(remaining.state.snapshot?.entries == [other])
        #expect(!remaining.isRetry(retry, for: film))
        _ = await remaining.restore(other, in: store)
        let empty = try #require(SettingsHiddenRecommendations(store))
        #expect(empty.state.phase == .ready)
        #expect(empty.state.snapshot == MovieFeedbackSnapshot(entries: [], exists: true))
        let reopened = rig.makeStore()
        _ = try await rig.loadedContext(reopened)
        #expect(reopened.state.snapshot == empty.state.snapshot)
    }

    @Test func heldRowCannotActAfterAnotherWindowWritesOrTheProfileChanges() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let saved = await store.hide(movieID: 951001, context: context)
        let original = try #require(saved)
        let held = try #require(SettingsHiddenRecommendations(store))
        let extra = await store.hide(movieID: 951002, context: context)
        let other = try #require(extra)
        _ = await held.restore(original, in: store)
        #expect(store.entries == [original, other])
        let refreshed = try #require(SettingsHiddenRecommendations(store))
        _ = await refreshed.restore(original, in: store)
        let hiddenAgain = await store.hide(movieID: 951001, context: context)
        let replacement = try #require(hiddenAgain)
        try #require(replacement.changeID != original.changeID)
        _ = await refreshed.restore(original, in: store)
        #expect(store.state.error == nil)
        #expect(store.entries == [replacement, other])

        let before = try #require(SettingsHiddenRecommendations(store))
        rig.users.selectedUser = nil
        #expect(SettingsHiddenRecommendations(store) == nil)
        rig.users.selectedUser = MovieTasteClubFixture.generous
        _ = try await rig.loadedContext(store)
        _ = await before.restore(replacement, in: store)
        #expect(store.entries.isEmpty)
        rig.users.selectedUser = MovieTasteClubFixture.strict
        _ = try await rig.loadedContext(store)
        _ = await before.restore(replacement, in: store)
        #expect(store.entries == [replacement, other])
        #expect(rig.files.writes.value == 4)
    }
}
