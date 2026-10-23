import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftActionTests {
    @Test func savedTextRatingRequiresTheSeparateResumeIntentAndListUsesExistingClubStack() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        var movie = data.movie(1)
        movie.ratings = [Rating(reviewerId: data.member.id, reviewerName: data.member.name,
            scores: [:], comment: "Bereits abgegeben")]
        try await fixture.prepare(movies: [movie])
        try await fixture.stage(movie.id, baseline: movie.ratings.first)
        let request = ClubHomeActionRequest(context: fixture.input.context, action: .ownRating(movieID: movie.id))
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input))
        let selection = try fixture.selection(movie.id)
        let session = try fixture.session(selection)
        #expect(session.request.resumeDraft == selection)
        let state = AppShellState()
        state.activate(context: fixture.input.context.writeContext)
        let list = ClubHomeActionResolver.resolve(.init(context: fixture.input.context, action: .ratingDrafts),
            input: fixture.input, drafts: fixture.catalog.snapshot)
        #expect(list == .navigate(.ratingDrafts))
        #expect(state.apply(.ratingDrafts, context: fixture.input.context.writeContext))
        #expect(state.clubPath == [.ratingDrafts])
        #expect(state.apply(.rating(session.request), context: fixture.input.context.writeContext))
        #expect(state.clubPath == [.ratingDrafts])
        #expect(state.presentation == .rating(session.request))
        #expect(fixture.home.missingRatingCount == 0)
    }

    @Test func removedChangedAndBacklogTargetsAreRejectedWhileUnrelatedStagingDoesNotRevokeTheTargetRevision() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        try await fixture.prepare(movies: [data.movie(1), data.movie(2)])
        let draft = try await fixture.stage(data.uuid(1))
        let selected = try fixture.selection(data.uuid(1))
        try await fixture.stage(data.uuid(2))
        if case .navigate(.rating) = fixture.resolve(selected) {} else { Issue.record("Unrelated staging must preserve this target") }
        var changed = draft
        changed.revision = UUID()
        changed.content.comment = "Neuere Eingabe"
        try fixture.store.stage(changed)
        expectUnavailable(fixture.resolve(selected))
        let current = try fixture.selection(data.uuid(1))
        #expect(try await fixture.store.remove(key: draft.key, matchingRevision: changed.revision))
        expectUnavailable(fixture.resolve(current))
        try await fixture.stage(data.uuid(1))
        let restored = try fixture.selection(data.uuid(1))
        fixture.base.movies.backlogMovies = [data.movie(1)]
        expectUnavailable(fixture.resolve(restored))
        try await fixture.settled()
        #expect(!fixture.presentation.resumable.contains { $0.id == data.uuid(1) })
    }

    @Test func profileAndGroupRoundtripsSynchronouslyRetireCapturedRequests() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        try await fixture.prepare()
        try await fixture.stage(data.uuid(1))
        let beforeProfile = try fixture.selection(data.uuid(1))
        fixture.base.users.selectedUser = fixture.base.users.users.last
        fixture.base.users.selectedUser = data.member
        expectUnavailable(fixture.resolve(beforeProfile))
        try await fixture.settled()
        expectUnavailable(fixture.resolve(beforeProfile))
        let beforeGroup = try fixture.selection(data.uuid(1))
        fixture.base.movies.activateGroup(id: "club-b", name: "B", refresh: false)
        fixture.base.users.activate(context: fixture.base.movies.ratingWriteContext)
        fixture.base.movies.activateGroup(id: "club-a", name: "A", refresh: false)
        fixture.base.users.activate(context: fixture.base.movies.ratingWriteContext)
        fixture.base.users.selectedUser = data.member
        expectUnavailable(fixture.resolve(beforeGroup))
        try await fixture.settled()
        expectUnavailable(fixture.resolve(beforeGroup))
    }

    @Test func twoWindowsShareDraftsButNeverAdoptEachOthersPresentationRights() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        try await fixture.stage(id)
        let firstSelection = try fixture.selection(id)
        let second = RatingDraftCatalogModel(store: fixture.store)
        defer { second.stop() }
        second.bind(movieStore: fixture.base.movies, userStore: fixture.base.users)
        try await dataSafetyEventually("The second window must reuse the same owner's metadata") {
            second.snapshot.status == .loaded
        }
        #expect(second.store === fixture.catalog.store)
        let action = ClubHomeActionRequest(context: firstSelection.context, action: .resumeRating(firstSelection))
        expectUnavailable(ClubHomeActionResolver.resolve(action, input: fixture.input, drafts: second.snapshot))
        let summary = try #require(second.snapshot.summaries.first)
        let secondSelection = try #require(ClubRatingDraftSelection(context: fixture.input.context,
            catalog: second.snapshot, summary: summary))
        let ownAction = ClubHomeActionRequest(context: secondSelection.context, action: .resumeRating(secondSelection))
        if case .navigate(.rating) = ClubHomeActionResolver.resolve(ownAction, input: fixture.input, drafts: second.snapshot) {
            #expect(secondSelection.summary.draftID == firstSelection.summary.draftID)
        } else { Issue.record("An explicit action in the second window must use its own rights") }
    }

    private func expectUnavailable(_ value: ClubHomeActionResolver.Resolution) {
        if case .unavailable(let message) = value { #expect(!message.isEmpty) }
        else { Issue.record("A stale draft intent must not navigate") }
    }
}
