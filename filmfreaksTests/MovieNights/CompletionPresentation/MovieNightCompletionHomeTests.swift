import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionHomeTests {
    @Test(arguments: [false, true])
    func completionSelectsTheNextNightAndUsesTheExistingContributionResolver(hasText: Bool) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        // The existing backlog fixture has a text-only contribution for member.
        // namesake has no contribution and shares the display name deliberately.
        f.users.selectedUser = hasText ? f.member : f.namesake
        var next = f.event
        next.id = UUID()
        next.proposedStart = f.control.instant.addingTimeInterval(86_400)
        f.nights.eventsByGroup[f.group] = [f.event, next]
        f.nights.persist()
        await f.nights.flushPendingPersistence()
        #expect(snapshot(f).nextMovieNight?.event.id == f.event.id)
        #expect(!snapshot(f).missingRatingMovieIDs.contains(f.backlog.id))
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        let after = snapshot(f)
        #expect(after.nextMovieNight?.event.id == next.id)
        #expect(!after.pendingResponseEventIDs.contains(f.event.id))
        #expect(after.missingRatingMovieIDs.contains(f.backlog.id) == !hasText)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings == f.backlog.ratings)
        #expect(f.nights.responsesByGroup[f.group, default: []].isEmpty)
        #expect(f.movieTransport.batches.isEmpty)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    private func snapshot(_ f: CompletionWorkflowFixture) -> ClubHomeSnapshot {
        let personal = ContentPersonalRatingContext(groupId: f.group, userGroupId: f.users.currentGroupId,
            selectedUser: f.users.selectedUser, members: f.users.users, writeContext: f.movies.ratingWriteContext)
        return ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(
            context: ClubHomeContext(writeContext: f.movies.ratingWriteContext, personalRatingContext: personal),
            movies: f.movies.movies, events: f.nights.events(for: f.group).map { .init(event: $0) },
            responses: [], goalsByYear: [:], now: f.control.instant, calendar: .current, timeZone: .current))
    }
}
