import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftCatalogStoreIntegrationTests {
    @Test func sameInjectedStoreSeesEditorStagingForSubmittedFilmWithoutChangingContributions() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        #expect(fixture.model.store === fixture.drafts.store)
        let originalMovies = fixture.movies.movies
        let editor = RatingDraftEditor(store: fixture.drafts.store, timing: fixture.drafts.clock)
        let context = try #require(fixture.context(movieID: fixture.watched.id))
        fixture.bind()
        try await dataSafetyEventually("Initial catalog did not finish") { fixture.model.snapshot.status == .loaded }
        await editor.activate(context: fixture.context(movieID: fixture.untouched.id), submittedRating: nil,
            isAvailable: true, isBacklog: false)
        #expect(!editor.hasDraft)
        #expect(fixture.model.snapshot.summaries.isEmpty)
        await editor.activate(context: context, submittedRating: fixture.watched.ratings.first,
            isAvailable: true, isBacklog: false)
        #expect(fixture.model.snapshot.summaries.isEmpty)
        #expect(!editor.hasDraft)
        let beforeEditSnapshot = fixture.model.snapshot
        let beforeEditReads = fixture.drafts.files.reads.count
        editor.editComment("Noch nicht abgegebene Änderung\n\nMit Absätzen  ")
        let draft = try #require(fixture.drafts.store.latestDraft(key: context.key))
        #expect(fixture.model.snapshot.summaries.first?.revision == draft.revision)
        #expect(fixture.model.snapshot.summaries.first?.canResume == true)
        #expect(fixture.model.snapshot.storeRevision == fixture.drafts.store.catalogRevision)
        #expect(fixture.model.isCurrent(fixture.model.snapshot))
        #expect(!fixture.model.isCurrent(beforeEditSnapshot))
        #expect(fixture.drafts.files.reads.count == beforeEditReads)
        #expect(fixture.movies.movies == originalMovies)
        #expect(fixture.movies.movies.first?.ratings == fixture.watched.ratings)
        #expect(fixture.movies.pendingRatingChangesCount == 0)
        #expect(fixture.movies.pendingCloudChangesCount == 0)
        #expect(fixture.drafts.files.writes == 0)
        // Repeating the same input is not a new draft revision or read request.
        let revision = fixture.drafts.store.catalogRevision
        try fixture.drafts.store.stage(draft)
        fixture.bind()
        #expect(fixture.drafts.store.catalogRevision == revision)
        #expect(fixture.drafts.files.reads.count == beforeEditReads)
    }

    @Test func catalogLoadingPreservesTheEditorsExistingBaselineConflictChoice() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        let key = fixture.drafts.key(group: nil, movie: fixture.watched.id)
        let original = try fixture.drafts.seed(key)
        let bytes = try fixture.drafts.diskBytes()
        fixture.bind()
        try await dataSafetyEventually("Baseline draft did not load") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.model.snapshot.summaries.first?.canResume == true)
        let editor = RatingDraftEditor(store: fixture.drafts.store, timing: fixture.drafts.clock)
        await editor.activate(context: fixture.context(movieID: fixture.watched.id),
            submittedRating: fixture.watched.ratings.first, isAvailable: true, isBacklog: false)
        #expect(editor.needsConflictChoice)
        #expect(!editor.canSubmit)
        #expect(editor.beginSubmission() == nil)
        #expect(fixture.drafts.store.latestDraft(key: key) == original)
        #expect(try fixture.drafts.diskBytes() == bytes)
        #expect(fixture.drafts.files.writes == 0)
        #expect(fixture.drafts.files.removes == 0)
    }

    @Test func boundCollectionExcludesBacklogAndRemovedDraftsWithoutDeletingThem() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        let key = fixture.drafts.key(group: nil, movie: fixture.watched.id)
        let backlogKey = fixture.drafts.key(group: nil, movie: fixture.backlog.id)
        let orphan = fixture.drafts.key(group: nil)
        try fixture.drafts.seed(key)
        try fixture.drafts.seed(backlogKey)
        try fixture.drafts.seed(orphan)
        let bytes = try fixture.drafts.diskBytes()
        fixture.bind()
        try await dataSafetyEventually("Current drafts were not read") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.model.snapshot.summaries.map(\.key) == [key])
        #expect(!fixture.drafts.files.reads.contains(fixture.drafts.url(backlogKey)))
        #expect(!fixture.drafts.files.reads.contains(fixture.drafts.url(orphan)))
        let previous = fixture.model.snapshot
        fixture.movies.isApplyingCloudUpdate = true
        fixture.movies.movies = [fixture.untouched]
        fixture.movies.isApplyingCloudUpdate = false
        #expect(!fixture.model.isCurrent(previous))
        #expect(fixture.model.snapshot.summaries.isEmpty)
        try await dataSafetyEventually("Removed draft remained in the catalog") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.model.snapshot.summaries.isEmpty)
        #expect(try fixture.drafts.diskBytes() == bytes)
        #expect(fixture.drafts.files.removes == 0)
    }

    @Test func lateActivationOfTheSameMemberGroupRestoresTheDraftUnderNewRights() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        let group = "other"
        fixture.movies.activateGroup(id: group, name: group, refresh: false)
        fixture.users.loadUsers(forGroupId: group, refresh: false)
        fixture.users.selectedUser = fixture.member
        let key = fixture.drafts.key(group: group, movie: fixture.untouched.id)
        let draft = try fixture.drafts.seed(key)
        let damaged = fixture.drafts.key(group: group, movie: fixture.watched.id)
        try AtomicRatingDraftFileAccess().writeDataAtomically(Data("broken".utf8), to: fixture.drafts.url(damaged))
        let bytes = try fixture.drafts.diskBytes()
        fixture.bind()
        try await dataSafetyEventually("Draft and read problem did not load") { fixture.model.snapshot.status == .partial }
        let previous = fixture.model.snapshot
        let readCount = fixture.drafts.files.reads.count
        let context = fixture.movies.ratingWriteContext

        fixture.users.activate(context: context)
        #expect(previous.scope?.memberGroupActivationID != fixture.users.groupActivationID)
        #expect(!fixture.model.isCurrent(previous))
        #expect(fixture.model.snapshot.status == .unavailable)
        try await dataSafetyEventually("Member activation did not renew the catalog") {
            fixture.model.snapshot.status == .partial
        }
        let renewed = fixture.model.snapshot
        #expect(fixture.model.isCurrent(renewed))
        #expect(!fixture.model.isCurrent(previous))
        #expect(renewed.requestID != previous.requestID)
        #expect(renewed.scope?.memberGroupActivationID == fixture.users.groupActivationID)
        #expect(renewed.scope?.writeContext == context)
        let readable = try #require(renewed.summaries.first { $0.key == key })
        #expect(readable.canResume)
        #expect(readable.draftID == draft.id)
        #expect(readable.revision == draft.revision)
        #expect(renewed.summaries.first(where: { $0.key == damaged })?.canResume == false)
        fixture.users.activate(context: context)
        #expect(fixture.model.snapshot == renewed)
        #expect(fixture.drafts.files.reads.count == readCount)
        let after = try fixture.drafts.diskBytes()
        #expect(after == bytes)
    }

    @Test func profileAndGroupRoundtripsInvalidatePresentationSynchronouslyWithoutYield() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        let key = fixture.drafts.key(group: nil, movie: fixture.watched.id)
        try fixture.drafts.seed(key)
        fixture.bind()
        try await dataSafetyEventually("Initial draft missing") { fixture.model.snapshot.status == .loaded }
        let beforeProfile = fixture.model.snapshot
        fixture.users.selectedUser = fixture.namesake
        #expect(fixture.model.snapshot.status == .unavailable)
        fixture.users.selectedUser = fixture.member
        #expect(!fixture.model.isCurrent(beforeProfile))
        #expect(fixture.model.snapshot.summaries.isEmpty)
        try await dataSafetyEventually("Profile roundtrip did not recapture") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.model.snapshot.scope?.profileActivationID != beforeProfile.scope?.profileActivationID)
        #expect(fixture.model.snapshot.summaries.map(\.key) == [key])
        let beforeGroup = fixture.model.snapshot
        fixture.activate("other")
        #expect(fixture.model.snapshot.status == .unavailable)
        fixture.activate(nil)
        #expect(!fixture.model.isCurrent(beforeGroup))
        #expect(fixture.model.snapshot.summaries.isEmpty)
        try await dataSafetyEventually("Group roundtrip did not recapture") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.model.snapshot.scope?.writeContext != beforeGroup.scope?.writeContext)
        #expect(fixture.model.snapshot.summaries.map(\.key) == [key])
        #expect(!fixture.model.isCurrent(beforeProfile))
    }

    @Test func noProfileForeignUserGroupAndUnconfirmedCollectionNeverExposeDrafts() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        fixture.users.selectedUser = nil
        fixture.bind()
        #expect(fixture.model.snapshot.status == .unavailable)
        #expect(fixture.drafts.files.reads.isEmpty)
        fixture.users.selectedUser = fixture.member
        fixture.users.currentGroupId = "default"
        #expect(fixture.model.snapshot.status == .unavailable)
        fixture.users.currentGroupId = nil
        fixture.movies.cacheLoadErrors[fixture.movies.groupKey(nil)] = "Controlled unreadable collection"
        #expect(fixture.model.snapshot.summaries.isEmpty)
        #expect(fixture.model.snapshot.status == .unavailable)
        #expect(fixture.drafts.files.reads.isEmpty)
    }
}
