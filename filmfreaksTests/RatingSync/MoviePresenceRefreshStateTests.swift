import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MoviePresenceRefreshStateTests {
    @Test func acknowledgedMovieDeletionCannotBeRestoredByAnOlderRefresh() {
        let movie = Movie(title: "Deleted", year: "2026")
        var state = MoviePresenceRefreshState()
        let revision = state.revision
        state.record(oldList: [movie], newList: [], watched: [], backlog: [], groupId: "a")
        let merged = state.overlay([CloudMovieEntry(movie: movie, isBacklog: false)], groupId: "a", startedAt: revision)
        #expect(merged.isEmpty)
    }

    @Test func localMetadataChangeDuringRefreshSurvivesItsResponse() {
        let old = Movie(title: "Old title", year: "2026")
        var edited = old
        edited.title = "New title"
        var state = MoviePresenceRefreshState()
        state.record(oldList: [old], newList: [edited], watched: [edited], backlog: [], groupId: "a")
        let merged = state.overlay([CloudMovieEntry(movie: old, isBacklog: false)], groupId: "a", startedAt: 0)
        #expect(merged.first?.movie.title == "New title")
    }

    @Test func listMoveUsesTheLatestMembership() {
        let movie = Movie(title: "Test", year: "2026")
        var state = MoviePresenceRefreshState()
        state.record(oldList: [movie], newList: [], watched: [], backlog: [], groupId: "a")
        state.record(oldList: [], newList: [movie], watched: [], backlog: [movie], groupId: "a")
        let merged = state.overlay([CloudMovieEntry(movie: movie, isBacklog: false)], groupId: "a", startedAt: 0)
        #expect(merged.count == 1)
        #expect(merged.first?.isBacklog == true)
    }

    @Test func laterRequestCanAcceptRemoteMovieRemoval() {
        let movie = Movie(title: "Test", year: "2026")
        var state = MoviePresenceRefreshState()
        state.record(oldList: [], newList: [movie], watched: [movie], backlog: [], groupId: "a")
        let merged = state.overlay([], groupId: "a", startedAt: state.revision)
        #expect(merged.isEmpty)
    }

    @Test func otherGroupsNeverReceiveMovieIntentions() {
        let movie = Movie(title: "Test", year: "2026")
        var state = MoviePresenceRefreshState()
        state.record(oldList: [], newList: [movie], watched: [movie], backlog: [], groupId: "a")
        let merged = state.overlay([], groupId: "b", startedAt: 0)
        #expect(merged.isEmpty)
    }

    @Test func unchangedListsDoNotCreateRevisionProtection() {
        let movie = Movie(title: "Test", year: "2026")
        var state = MoviePresenceRefreshState()
        state.record(oldList: [movie], newList: [movie], watched: [movie], backlog: [], groupId: nil)
        #expect(state.revision == 0)
    }
}
