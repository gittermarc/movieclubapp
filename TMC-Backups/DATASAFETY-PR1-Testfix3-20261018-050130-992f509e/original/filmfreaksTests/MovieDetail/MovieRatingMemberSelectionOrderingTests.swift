import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingMemberSelectionOrderingTests {
    @Test func selectionWaitsForTheDraftWriteAndRejectsASecondSelectionWhileWaiting() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let other = User(name: "Michi")
        let third = User(name: "Drittes Mitglied")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers(additionalMembers: [other, third])
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let oldContext = try #require(session.editor.context)
        session.editor.editComment("Vor dem Profilwechsel sicher schreiben")
        disk.pauseNextWrite = true
        let changing = Task { await session.selectMember(id: other.id, movieStore: movies, userStore: users) }
        defer { disk.release.signal() }
        let started = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(started)
        guard started else {
            disk.release.signal()
            _ = await changing.value
            return
        }

        #expect(session.isSelectingMember)
        #expect(users.selectedUser?.id == fixture.reviewerID)
        #expect(session.editor.context == oldContext)
        let duplicate = await session.selectMember(id: third.id, movieStore: movies, userStore: users)
        #expect(!duplicate)
        #expect(users.selectedUser?.id == fixture.reviewerID)
        // A final queued text update can arrive after the switch was tapped.
        // Selection must also checkpoint that newer revision before changing key.
        session.editor.editComment("Vor dem Profilwechsel sicher schreiben, mit letztem Zusatz")
        disk.release.signal()
        let changed = await changing.value

        #expect(changed)
        #expect(!session.isSelectingMember)
        #expect(users.selectedUser?.id == other.id)
        #expect(session.editor.context?.key.reviewerId == other.id)
        #expect(session.editor.content.comment.isEmpty)
        let restarted = fixture.makeFlowDraftStore()
        let preserved = try await restarted.load(key: oldContext.key)
        #expect(preserved?.content.comment == "Vor dem Profilwechsel sicher schreiben, mit letztem Zusatz")
        #expect(disk.writes == 2)
        #expect(!disk.performedOperationOnMainThread)
    }

    @Test(arguments: [InterveningChange.memberRemoved, .groupChanged, .selectionChanged])
    func changedContextWhileCheckpointingCannotApplyTheStaleMemberSelection(change: InterveningChange) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        try fixture.persistence.saveMoviesImmediately([fixture.movie], groupId: "group-b")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "group-b")
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let other = User(name: "Michi")
        let third = User(name: "Drittes Mitglied")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers(additionalMembers: [other, third])
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let oldContext = try #require(session.editor.context)
        session.editor.editComment("Gehört weiterhin zum ursprünglichen Mitglied in Gruppe A")
        disk.pauseNextWrite = true
        let changing = Task { await session.selectMember(id: other.id, movieStore: movies, userStore: users) }
        defer { disk.release.signal() }
        let started = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(started)
        guard started else {
            disk.release.signal()
            _ = await changing.value
            return
        }

        switch change {
        case .memberRemoved:
            users.users.removeAll { $0.id == other.id }
        case .groupChanged:
            movies.joinGroup(withInviteCode: "group-b")
            users.currentGroupId = "group-b"
        case .selectionChanged:
            users.selectedUser = third
        }
        let expectedSelectionID = users.selectedUser?.id
        disk.release.signal()
        let changed = await changing.value

        #expect(!changed)
        #expect(!session.isSelectingMember)
        #expect(users.selectedUser?.id == expectedSelectionID)
        #expect(users.selectedUser?.id != other.id)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        let restarted = fixture.makeFlowDraftStore()
        let preserved = try await restarted.load(key: oldContext.key)
        #expect(preserved?.content.comment == "Gehört weiterhin zum ursprünglichen Mitglied in Gruppe A")
        if change == .groupChanged {
            #expect(!session.isCurrent(movieStore: movies, userStore: users))
            #expect(session.shouldDismiss)
        }
    }

    nonisolated enum InterveningChange: Equatable, Sendable {
        case memberRemoved
        case groupChanged
        case selectionChanged
    }
}
