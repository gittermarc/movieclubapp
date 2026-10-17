import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftContextResolverTests {
    @Test func canonicalUUIDAndStandardGroupContextsResolveWithoutChangingWriteRoute() throws {
        let member = User(name: "Marc")
        let movieId = UUID()
        let groupId = UUID().uuidString
        let writeContext = MovieRatingWriteContext(groupId: groupId, activationID: UUID())
        let resolved = try #require(RatingDraftContextResolver.context(
            groupId: " \(groupId)\n", userGroupId: groupId.lowercased(), selectedUser: member,
            members: [member], movieId: movieId, writeContext: writeContext
        ))
        #expect(resolved.key.groupId == groupId.lowercased())
        #expect(resolved.key.movieId == movieId)
        #expect(resolved.key.reviewerId == member.id)
        #expect(resolved.writeContext == writeContext)

        let standard = RatingDraftContextResolver.context(
            groupId: nil, userGroupId: " \n ", selectedUser: member,
            members: [member], movieId: movieId,
            writeContext: MovieRatingWriteContext(groupId: nil, activationID: UUID())
        )
        #expect(standard?.key.groupId == nil)
        #expect(standard != nil)
    }

    @Test func groupTransitionAndStaleWriteContextCannotBorrowTheOldSelectedMember() {
        let member = User(name: "Marc")
        let movieId = UUID()
        let writeContext = MovieRatingWriteContext(groupId: "group-b", activationID: UUID())
        let switching = RatingDraftContextResolver.context(
            groupId: "group-b", userGroupId: "group-a", selectedUser: member,
            members: [member], movieId: movieId, writeContext: writeContext
        )
        let staleWriteContext = RatingDraftContextResolver.context(
            groupId: "group-a", userGroupId: "group-a", selectedUser: member,
            members: [member], movieId: movieId, writeContext: writeContext
        )
        let namedDefault = RatingDraftContextResolver.context(
            groupId: "default", userGroupId: nil, selectedUser: member,
            members: [member], movieId: movieId,
            writeContext: MovieRatingWriteContext(groupId: "default", activationID: UUID())
        )
        #expect(switching == nil)
        #expect(staleWriteContext == nil)
        #expect(namedDefault == nil)
    }

    @Test func absentSelectionAndRemovedMembersDoNotCreateAnOwnedContext() {
        let member = User(name: "Marc")
        let writeContext = MovieRatingWriteContext(groupId: nil, activationID: UUID())
        let noSelection = RatingDraftContextResolver.context(
            groupId: nil, userGroupId: nil, selectedUser: nil,
            members: [member], movieId: UUID(), writeContext: writeContext
        )
        let removed = RatingDraftContextResolver.context(
            groupId: nil, userGroupId: nil, selectedUser: member,
            members: [User(name: member.name)], movieId: UUID(), writeContext: writeContext
        )
        #expect(noSelection == nil)
        #expect(removed == nil)
    }

    @Test func memberRenamePreservesKeyAndUsesCurrentMemberDisplayName() throws {
        let member = User(name: "Marc")
        let renamed = User(id: member.id, name: "Neuer Name")
        let movieId = UUID()
        let writeContext = MovieRatingWriteContext(groupId: "group", activationID: UUID())
        let original = try #require(RatingDraftContextResolver.context(
            groupId: "group", userGroupId: "group", selectedUser: member,
            members: [member], movieId: movieId, writeContext: writeContext
        ))
        let current = try #require(RatingDraftContextResolver.context(
            groupId: "group", userGroupId: "group", selectedUser: member,
            members: [renamed], movieId: movieId, writeContext: writeContext
        ))
        #expect(current.key == original.key)
        #expect(current == original)
        #expect(current.reviewerName == renamed.name)
    }

    @Test func stableReviewerIDWinsOverNamesAndRememberedLegacyID() {
        let reviewerId = UUID()
        let legacy = Rating(reviewerName: "Marc", scores: [.action: 1])
        let own = Rating(reviewerId: reviewerId, reviewerName: "Umbenannt", scores: [.action: 3])
        let other = Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [.action: 2])
        let resolved = RatingDraftContextResolver.rating(
            in: [other, legacy, own], reviewerId: reviewerId,
            reviewerName: "Marc", members: [User(id: reviewerId, name: "Marc")],
            baselineRatingID: legacy.id
        )
        #expect(resolved == own)
    }

    @Test func rememberedLegacyRatingIDSurvivesMemberRename() {
        let legacy = Rating(reviewerName: "Bisheriger Name", scores: [.action: 3], comment: "Abgegeben")
        let resolved = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: UUID(), reviewerName: "Neuer Name",
            members: [], baselineRatingID: legacy.id
        )
        #expect(resolved == legacy)
    }

    @Test func coldOpenResolvesRenamedLegacyBaselineAfterLoadingTheDraft() async throws {
        let directory = try TemporaryDirectory()
        let member = User(name: "Neuer Name")
        let movieId = UUID()
        let context = try #require(RatingDraftContextResolver.context(
            groupId: nil, userGroupId: nil, selectedUser: member,
            members: [member], movieId: movieId,
            writeContext: MovieRatingWriteContext(groupId: nil, activationID: UUID())
        ))
        let legacy = Rating(reviewerName: "Bisheriger Name", scores: [.music: 3], comment: "Abgegeben")
        let draft = RatingDraft(
            key: context.key,
            content: RatingDraftContent(scores: [.music: 3], comment: "  Noch nicht fertig\n\nWeiter  "),
            updatedAt: Date(timeIntervalSince1970: 1_800_000_000), baseline: legacy
        )
        let originalStore = RatingDraftStore(rootURL: directory.url, debounce: 600)
        _ = try await originalStore.load(key: context.key)
        try originalStore.stage(draft)
        try await originalStore.flush()

        let reopened = RatingDraftEditor(store: RatingDraftStore(rootURL: directory.url, debounce: 600))
        let initialRating = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: member.id, reviewerName: member.name, members: [member]
        )
        #expect(initialRating == nil)
        await reopened.activate(context: context, submittedRating: initialRating, isAvailable: true, isBacklog: false)
        let resolved = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: member.id, reviewerName: member.name,
            members: [member], baselineRatingID: reopened.baselineRatingID
        )
        reopened.refreshSubmittedRating(resolved, isAvailable: true, isBacklog: false)

        #expect(resolved == legacy)
        #expect(!reopened.needsConflictChoice)
        #expect(reopened.hasDraft)
        #expect(reopened.hasPendingChanges)
        #expect(reopened.content == draft.content)
    }

    @Test func legacyNameFallbackRequiresOneUnambiguousUnidentifiedContribution() {
        let member = User(name: "marc")
        let legacy = Rating(reviewerName: "  Marc\n", scores: [.action: 3])
        let resolved = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: member.id, reviewerName: member.name, members: [member]
        )
        let ambiguous = RatingDraftContextResolver.rating(
            in: [legacy, Rating(reviewerName: "Marc", scores: [.humor: 1])],
            reviewerId: member.id, reviewerName: member.name, members: [member]
        )
        #expect(resolved == legacy)
        #expect(ambiguous == nil)
    }

    @Test func knownOtherReviewerCannotBeMatchedByNameOrRememberedRatingID() {
        let other = Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [.action: 3])
        let resolved = RatingDraftContextResolver.rating(
            in: [other], reviewerId: UUID(), reviewerName: "Marc", members: [],
            baselineRatingID: other.id
        )
        #expect(resolved == nil)
    }

    @Test func twoMembersWithTheSameNameDoNotBorrowOneLegacyRating() {
        let member = User(name: "Marc")
        let namesake = User(name: "  MARC\n")
        let legacy = Rating(reviewerName: "Marc", scores: [:], comment: "Nicht eindeutig")

        let resolved = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: member.id, reviewerName: member.name,
            members: [member, namesake]
        )

        #expect(resolved == nil)
    }

    @Test func blankNameAndDeletedLegacyContributionRemainAbsent() {
        let legacy = Rating(reviewerName: "Marc", scores: [.action: 3])
        let unnamed = RatingDraftContextResolver.rating(
            in: [legacy], reviewerId: UUID(), reviewerName: " \n ", members: []
        )
        let deleted = RatingDraftContextResolver.rating(
            in: [], reviewerId: UUID(), reviewerName: "Marc", members: [], baselineRatingID: legacy.id
        )
        #expect(unnamed == nil)
        #expect(deleted == nil)
    }
}
