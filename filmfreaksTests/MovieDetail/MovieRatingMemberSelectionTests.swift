import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingMemberSelectionTests {
    @Test func explicitMemberChangeFlushesBothDraftsAndRestoresThePreviousMembersInputs() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let other = User(name: "Michi")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers(additionalMembers: [other])
        let first = try #require(users.selectedUser)
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let firstKey = try #require(session.editor.context?.key)
        let rawComment = "  Marcs Entwurf.\n\nMit unverändertem Absatz.  "
        session.editor.editComment(rawComment)
        session.editor.editFazit(8)

        let changedToOther = await session.selectMember(id: other.id, movieStore: movies, userStore: users)

        #expect(changedToOther)
        #expect(users.selectedUser?.id == other.id)
        let secondKey = try #require(session.editor.context?.key)
        #expect(secondKey.reviewerId == other.id)
        #expect(session.editor.content.comment.isEmpty)
        session.editor.editComment("Michis eigener Text")

        let changedBack = await session.selectMember(id: first.id, movieStore: movies, userStore: users)

        #expect(changedBack)
        #expect(session.editor.context?.key == firstKey)
        #expect(session.editor.content.comment == rawComment)
        #expect(session.editor.content.fazitScore == 8)
        #expect(session.editor.hasPendingChanges)
        #expect(session.memberSelectionError == nil)
        let restarted = fixture.makeFlowDraftStore()
        let firstRestored = try await restarted.load(key: firstKey)
        let secondRestored = try await restarted.load(key: secondKey)
        #expect(firstRestored?.content.comment == rawComment)
        #expect(secondRestored?.content.comment == "Michis eigener Text")
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func failedDraftFlushKeepsThePreviousSelectionAndContextUntilRetrySucceeds() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let other = User(name: "Michi")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers(additionalMembers: [other])
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let context = try #require(session.editor.context)
        session.editor.editComment("  Muss vor dem Profilwechsel gesichert werden.  ")
        let revision = try #require(drafts.latestDraft(key: context.key)?.revision)
        disk.failWrites = true

        let rejected = await session.selectMember(id: other.id, movieStore: movies, userStore: users)

        #expect(!rejected)
        #expect(users.selectedUser?.id == fixture.reviewerID)
        #expect(session.editor.context == context)
        #expect(session.editor.content.comment == "  Muss vor dem Profilwechsel gesichert werden.  ")
        #expect(drafts.latestDraft(key: context.key)?.revision == revision)
        #expect(session.memberSelectionError != nil)
        #expect(session.editor.errorMessage != nil)
        #expect(!session.isSelectingMember)
        #expect(!session.shouldDismiss)
        disk.failWrites = false

        let retried = await session.selectMember(id: other.id, movieStore: movies, userStore: users)

        #expect(retried)
        #expect(users.selectedUser?.id == other.id)
        #expect(session.editor.context?.key.reviewerId == other.id)
        #expect(session.memberSelectionError == nil)
        let restarted = fixture.makeFlowDraftStore()
        let preserved = try await restarted.load(key: context.key)
        #expect(preserved?.revision == revision)
        #expect(preserved?.content.comment == "  Muss vor dem Profilwechsel gesichert werden.  ")
    }

    @Test func anInitiallyMissingProfileCanBeSelectedWithinTheSameFlow() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        users.selectedUser = nil
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        #expect(session.editor.context == nil)
        #expect(!session.editor.canEdit)

        let selected = await session.selectMember(id: fixture.reviewerID, movieStore: movies, userStore: users)

        #expect(selected)
        #expect(users.selectedUser?.id == fixture.reviewerID)
        #expect(session.editor.context?.key.reviewerId == fixture.reviewerID)
        #expect(session.editor.canEdit)
        #expect(!session.editor.hasDraft)
        #expect(!session.editor.hasPendingChanges)
        #expect(movies.movies.first?.ratings.isEmpty == true)
    }
}
