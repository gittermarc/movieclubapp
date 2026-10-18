import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryLocalDataIntegrationTests {
    @Test func offlineDiscoveryDoesNotAlterActualSavedRatingOutboxOrUnsavedDraft() async throws {
        let context = GroupDiscoveryTestFixtures.context(), center = NotificationCenter()
        let fixture = try MovieRatingIntegrationFixture(groupId: context.id)
        defer { fixture.cleanup() }
        GroupDiscoveryTestFixtures.cache(context, in: fixture.defaults, center: center)
        fixture.defaults.set(context.name, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        fixture.defaults.set("Marc", forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName)
        let movies = fixture.makeStore()
        let originalActivation = movies.ratingWriteContext
        _ = await movies.upsertRating(for: fixture.movie.id, rating: fixture.rating("Lokal angenommen"))
        movies.ratingSyncCoordinator?.cancelScheduledFlush()
        let pendingBefore = try fixture.pending(movies, groupId: context.id)
        #expect(pendingBefore.count == 1)
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, debounce: 600)
        let key = RatingDraftKey(groupId: context.id, movieId: fixture.movie.id, reviewerId: fixture.reviewerID)
        _ = try await drafts.load(key: key)
        let draft = RatingDraftStorageTestFixtures.draft(key: key, comment: "Noch nicht abgegeben")
        try drafts.stage(draft)
        try await drafts.flush()
        let draftURL = GroupScopedStorage.ratingDraftURL(root: fixture.rootURL, key: key)
        let journalURL = fixture.journal.base.journalURL(groupId: context.id)
        let draftBytes = try Data(contentsOf: draftURL)
        let outboxBytes = try Data(contentsOf: journalURL)
        let moviesBefore = try fixture.persistence.loadMoviesStrict(groupId: context.id)
        let contextsBefore = GroupContextStore.loadDict(defaults: fixture.defaults)
        let reader = GroupDiscoveryTestReader()
        reader.account = .temporarilyUnavailable
        let groups = CloudKitGroupStore(reader: reader, defaults: fixture.defaults, notificationCenter: center)
        let result = await groups.refresh()

        #expect(result.phase == .failed && !result.isConfirmedEmpty)
        #expect(reader.requestedScopes.isEmpty && reader.requestedRoots.isEmpty)
        #expect(movies.ratingWriteContext == originalActivation)
        #expect(movies.currentGroupId == context.id)
        #expect(fixture.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) == context.id)
        #expect(fixture.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
        #expect(GroupContextStore.loadDict(defaults: fixture.defaults) == contextsBefore)
        #expect(try fixture.pending(movies, groupId: context.id) == pendingBefore)
        #expect(try fixture.persistence.loadMoviesStrict(groupId: context.id) == moviesBefore)
        #expect(try Data(contentsOf: draftURL) == draftBytes)
        #expect(try Data(contentsOf: journalURL) == outboxBytes)
        let restoredDrafts = RatingDraftStore(rootURL: fixture.rootURL)
        #expect(try await restoredDrafts.load(key: key) == draft)
        #expect(fixture.cloud.sent.isEmpty)
    }
}
