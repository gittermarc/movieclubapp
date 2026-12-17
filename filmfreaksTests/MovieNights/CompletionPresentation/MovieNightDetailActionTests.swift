import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightDetailActionTests {
    @Test func onlyANewDetailForTheOriginalMemberCanRecoverAfterAGroupRoundTrip() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let original = identity(f)
        f.control.stopAfter = .intent
        let result = await f.coordinator.complete(try f.request())
        let entries = try f.journal.entries()
        let saved = try #require(entries.values.first)
        #expect(saved.id == result.operationID)
        #expect(original.canOpenCompletionForm(eventID: f.event.id, pending: saved))
        #expect(!original.canOpenCompletionForm(eventID: UUID(), pending: saved))
        var finished = saved
        finished.stage = .finished
        #expect(!original.canOpenCompletionForm(eventID: f.event.id, pending: finished))

        f.activate("completion-other")
        #expect(!identity(f).canOpenCompletionForm(eventID: f.event.id, pending: saved))
        f.activate(f.group)
        #expect(!original.canOpenCompletionForm(eventID: f.event.id, pending: saved))
        f.users.selectedUser = f.namesake
        #expect(!identity(f).canOpenCompletionForm(eventID: f.event.id, pending: saved))
        f.users.selectedUser = nil
        #expect(!identity(f).canOpenCompletionForm(eventID: f.event.id, pending: saved))
        f.users.selectedUser = f.member
        #expect(identity(f).canOpenCompletionForm(eventID: f.event.id, pending: saved))
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        #expect(form.operationID == saved.id && !form.canEdit)
        let after = try f.journal.entries()
        #expect(after == entries)
        await f.cleanup()
    }

    @Test(arguments: ["profile", "members", "userActivation", "group"])
    func deselectionCanOnlyStartAFreshRatingRouteUntilTheNextChange(change: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        _ = await f.coordinator.complete(try f.request())
        let event = try #require(f.nights.events(for: f.group).first)
        let detail = identity(f)
        let old = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        f.users.selectedUser = nil
        #expect(detail.canStartNewRatingRoute)
        #expect(!detail.isCurrent && !old.isCurrent)
        #expect(!detail.canOpenCompletionForm(eventID: event.id, pending: nil))
        let fresh = try #require(MovieNightRatingRoute(event: event, movies: f.movies, users: f.users, nights: f.nights))
        #expect(fresh.isCurrent && f.users.selectedUser == nil)
        switch change {
        case "profile":
            f.users.selectedUser = f.member
            f.users.selectedUser = nil
        case "members":
            f.users.users = [f.member]
            f.users.users = [f.member, f.namesake]
        case "userActivation":
            f.users.currentGroupId = "completion-other"
            f.users.currentGroupId = f.group
        default:
            f.activate("completion-other")
            f.activate(f.group)
            f.users.selectedUser = nil
        }
        #expect(!detail.canStartNewRatingRoute)
        #expect(!detail.isCurrent && !fresh.isCurrent && !old.isCurrent)
        let ratings = try f.movies.ratingJournal.entries(groupId: f.group)
        #expect(ratings.isEmpty)
        await f.cleanup()
    }

    private func identity(_ f: CompletionWorkflowFixture) -> MovieNightPresentationIdentity {
        MovieNightPresentationIdentity(movies: f.movies, users: f.users, nights: f.nights)
    }
}
