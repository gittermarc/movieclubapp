import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppSettingsNavigationTests {
    @Test func settingsNavigationPreservesOtherTabsAndItsOwnSubpage() {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        state.apply(.movie(UUID()), context: context)
        let movie = state.movieSelection
        state.clubPath = [.calendar]
        state.settingsPath = [.appearance]

        #expect(state.apply(.settings, context: context))
        #expect(state.selectedTab == .settings)
        #expect(state.presentation == nil)
        #expect(state.settingsPath == [.appearance])
        #expect(state.movieSelection == movie)
        #expect(state.clubPath == [.calendar])
        #expect(state.apply(.discover(focusSearch: false), context: context))
        #expect(state.apply(.settings, context: context))
        #expect(state.settingsPath == [.appearance])
    }

    @Test func settingsPathClearsOnRealGroupActivationButNotRedundantActivation() {
        let state = AppShellState()
        let first = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: first)
        state.apply(.settings, context: first)
        state.settingsPath = [.collectionRecovery]
        state.activate(context: first)
        #expect(state.settingsPath == [.collectionRecovery])

        state.activate(context: MovieRatingWriteContext(groupId: "b", activationID: UUID()))
        #expect(state.selectedTab == .settings)
        #expect(state.settingsPath.isEmpty)
        #expect(!state.apply(.settings, context: first))
    }

    @Test func eachWindowOwnsItsSettingsNavigation() {
        let first = AppShellState()
        let second = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        first.activate(context: context)
        second.activate(context: context)
        first.apply(.settings, context: context)
        first.settingsPath = [.streamingRegion]

        #expect(second.selectedTab == .club)
        #expect(second.settingsPath.isEmpty)
        #expect(second.presentation == nil)
    }

    @Test func syncDetailsAndRecoveryUseTheSameRetainedPathAndRejectAnOldActivation() {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        state.apply(.settings, context: context)
        state.settingsPath = [.syncDetails, .collectionRecovery]

        state.activate(context: context)
        state.apply(.discover(focusSearch: false), context: context)
        state.apply(.settings, context: context)
        #expect(state.settingsPath == [.syncDetails, .collectionRecovery])

        state.activate(context: MovieRatingWriteContext(groupId: "a", activationID: UUID()))
        #expect(state.settingsPath.isEmpty)
        #expect(!state.apply(.settings, context: context))
    }
}
