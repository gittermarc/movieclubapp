import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingFlowSessionIdentityTests {
    @Test(arguments: [MovieRatingFlowRequest.Entry.ownRating, .groupRatings])
    func eachEntryCapturesTheMovieAndOriginalActivation(entry: MovieRatingFlowRequest.Entry) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let originalContext = movies.ratingWriteContext
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts, entry: entry)

        await session.activate(movieStore: movies, userStore: users)

        #expect(session.request.entry == entry)
        #expect(session.request.movieId == fixture.movie.id)
        #expect(session.request.writeContext == originalContext)
        #expect(session.editor.context?.writeContext == originalContext)
        #expect(session.editor.context?.key.groupId == "group-a")
        #expect(session.editor.context?.key.reviewerId == fixture.reviewerID)
        #expect(session.editor.canEdit)
        #expect(!session.editor.hasDraft)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func profileSwitchKeepsBothKeysAndResumesTheFirstMembersRawInput() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let otherMember = User(name: "Michi")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers(additionalMembers: [otherMember])
        let firstMember = try #require(users.selectedUser)
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let firstKey = try #require(session.editor.context?.key)
        let rawComment = "  Marcs Absatz.\n\nEine zweite Zeile.  "
        session.editor.editComment(rawComment)
        session.editor.editFazit(8)

        users.selectedUser = otherMember
        await session.activate(movieStore: movies, userStore: users)
        let secondKey = try #require(session.editor.context?.key)
        #expect(session.editor.content.comment.isEmpty)
        #expect(secondKey.reviewerId == otherMember.id)
        session.editor.editComment("Michis eigener Text")

        users.selectedUser = firstMember
        await session.activate(movieStore: movies, userStore: users)

        #expect(!session.shouldDismiss)
        #expect(session.editor.context?.key == firstKey)
        #expect(session.editor.content.comment == rawComment)
        #expect(session.editor.content.fazitScore == 8)
        #expect(session.editor.hasDraft)
        #expect(drafts.latestDraft(key: secondKey)?.content.comment == "Michis eigener Text")
        let reopened = fixture.makeFlowDraftStore()
        let firstRestored = try await reopened.load(key: firstKey)
        let secondRestored = try await reopened.load(key: secondKey)
        #expect(firstRestored?.content.comment == rawComment)
        #expect(secondRestored?.content.comment == "Michis eigener Text")
        #expect(movies.movies.first?.ratings.isEmpty == true)
    }

    @Test func memberRenamePreservesTheSameEditorRevisionAndUpdatesSubmissionName() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let editor = session.editor
        let key = try #require(editor.context?.key)
        editor.editComment("  Angefangener Text bleibt bestehen.  ")
        let originalRevision = try #require(drafts.latestDraft(key: key)?.revision)
        let renamed = User(id: fixture.reviewerID, name: "Marc umbenannt")
        users.users = [renamed]
        users.selectedUser = renamed

        session.refresh(movieStore: movies, userStore: users)
        await session.activate(movieStore: movies, userStore: users)

        #expect(session.editor === editor)
        #expect(session.editor.context?.key == key)
        #expect(session.editor.context?.reviewerName == renamed.name)
        #expect(drafts.latestDraft(key: key)?.revision == originalRevision)
        #expect(session.editor.content.comment == "  Angefangener Text bleibt bestehen.  ")
        #expect(!session.editor.needsConflictChoice)
        let result = await session.save(movieStore: movies, userStore: users)
        #expect(result == .saved)
        #expect(movies.movies.first?.ratings.first?.reviewerName == renamed.name)
    }

    @Test func reopenedLegacyDraftKeepsItsBaselineIdentityAfterMemberRename() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let legacy = Rating(reviewerName: "Marc", scores: [.action: 2], comment: "Abgegebene Fassung")
        var seeded = fixture.movie
        seeded.ratings = [legacy]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let firstDrafts = fixture.makeFlowDraftStore()
        let first = fixture.makeFlowSession(movieStore: movies, draftStore: firstDrafts)
        await first.activate(movieStore: movies, userStore: users)
        #expect(first.submittedRating(movieStore: movies, userStore: users)?.id == legacy.id)
        first.editor.editComment("Mein fortzusetzender Entwurf")
        let didCheckpoint = await first.close()
        #expect(didCheckpoint)
        let renamed = User(id: fixture.reviewerID, name: "Marc umbenannt")
        users.users = [renamed]
        users.selectedUser = renamed
        let resumed = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())

        await resumed.activate(movieStore: movies, userStore: users)

        #expect(resumed.editor.baselineRatingID == legacy.id)
        #expect(resumed.submittedRating(movieStore: movies, userStore: users)?.id == legacy.id)
        #expect(resumed.editor.content.comment == "Mein fortzusetzender Entwurf")
        #expect(!resumed.editor.needsConflictChoice)
        #expect(resumed.editor.canSubmit)
    }

    @Test(arguments: [true, false])
    func groupReturnDoesNotReviveTheOriginalPresentation(refreshWhileAway: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        try fixture.persistence.saveMoviesImmediately([fixture.movie], groupId: "group-b")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "group-b")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        let activation = session.request.writeContext
        session.editor.editComment("Nur Gruppe A gehört dieser Entwurf.")

        movies.joinGroup(withInviteCode: "group-b")
        users.currentGroupId = "group-b"
        if refreshWhileAway { session.refresh(movieStore: movies, userStore: users) }
        movies.joinGroup(withInviteCode: "group-a")
        users.currentGroupId = "group-a"
        session.refresh(movieStore: movies, userStore: users)
        let didCheckpoint = await session.close()

        #expect(didCheckpoint)
        #expect(session.shouldDismiss)
        #expect(session.request.writeContext == activation)
        #expect(movies.ratingWriteContext != activation)
        #expect(!session.isCurrent(movieStore: movies, userStore: users))
        #expect(!session.editor.canEdit)
        let staleSave = await session.save(movieStore: movies, userStore: users)
        #expect(staleSave == nil)
        let reopened = fixture.makeFlowDraftStore()
        let retained = try await reopened.load(key: key)
        #expect(retained?.content.comment == "Nur Gruppe A gehört dieser Entwurf.")
        #expect(movies.movies.first?.ratings.isEmpty == true)
        let pendingA = try fixture.pending(movies, groupId: "group-a")
        let pendingB = try fixture.pending(movies, groupId: "group-b")
        #expect(pendingA.isEmpty)
        #expect(pendingB.isEmpty)
    }

    @Test func changingOnlyTheMemberStoresGroupInvalidatesAndCheckpointsTheOldKey() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let originalKey = try #require(session.editor.context?.key)
        session.editor.editComment("Vor dem Gruppenwechsel des Mitglieder-Stores")

        users.currentGroupId = "group-b"
        session.refresh(movieStore: movies, userStore: users)
        let didCheckpoint = await session.close()

        #expect(didCheckpoint)
        #expect(session.shouldDismiss)
        #expect(session.context(movieStore: movies, userStore: users) == nil)
        let reopened = fixture.makeFlowDraftStore()
        let retained = try await reopened.load(key: originalKey)
        #expect(retained?.content.comment == "Vor dem Gruppenwechsel des Mitglieder-Stores")
    }
}
