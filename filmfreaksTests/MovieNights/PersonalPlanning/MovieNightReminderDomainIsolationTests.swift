import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderDomainIsolationTests {
    private func encoded<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }

    /// Include the real fixture's domain values and durable queues. A preference
    /// write must not act like a response, planning command or completion.
    private func domainState(_ f: CompletionWorkflowFixture) throws -> [String: Data] {
        [
            "movies": try encoded(f.movies.movies),
            "backlog": try encoded(f.movies.backlogMovies),
            "members": try encoded(f.users.users),
            "selectedMember": try encoded(f.users.selectedUser),
            "events": try encoded(f.nights.eventsByGroup),
            "responses": try encoded(f.nights.responsesByGroup),
            "activity": try encoded(f.nights.activityByGroup),
            "presets": try encoded(f.nights.presetsByGroup),
            "planningRecords": try encoded(f.nights.planningRecords),
            "polls": try encoded(f.nights.pollsByGroup),
            "pollBallots": try encoded(f.nights.pollBallotsByGroup),
            "pollRecords": try encoded(f.nights.pollRecords),
            "pollFinalizations": try encoded(f.nights.pollFinalizations),
            "completionJournal": try encoded(f.journal.entries()),
            "movieQueue": try encoded(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group)),
            "ratingQueue": try encoded(f.movies.ratingJournal.entries(groupId: f.group)),
            "nightQueue": try encoded(f.nightJournal.entriesConfirmed(groupId: f.group)),
            "pendingCounts": try encoded([f.movies.pendingCloudChangesCount,
                f.movies.pendingRatingChangesCount, f.users.pendingCloudChangesCount,
                f.nights.pendingCloudChangesByGroup[f.group] ?? 0]),
            "permitCounts": try encoded([f.nights.planningPermits.count,
                f.nights.completionPermits.count, f.nights.pollPermits.count])
        ]
    }

    @Test func workflowKeepsNotificationIdentityLocalAndPersistsTheGroupSelection() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        try await withPlanningFixture { f in
            let defaults = f.resources.defaults
            #expect(f.notificationIdentity.id == f.member.id)
            #expect(f.notificationIdentity.name == f.member.name)
            #expect(CurrentUserIdentityStore.currentUserId(defaults: defaults) == nil)
            #expect(CurrentUserIdentityStore.currentUserName(defaults: defaults) == nil)

            f.users.selectedUser = f.namesake
            #expect(f.notificationIdentity.id == f.namesake.id)
            #expect(SelectedUserSelectionStore.selectedUserId(groupId: f.group, defaults: defaults) == f.namesake.id)
            // Same display name, different UUID. The unselected group needs the legacy fallback.
            f.users.loadUsers(forGroupId: "completion-other", refresh: false)
            #expect(f.users.selectedUser?.id == f.namesake.id)
            f.users.selectedUser = nil
            #expect(f.notificationIdentity.id == nil)
            #expect(f.notificationIdentity.name == nil)
            f.users.loadUsers(forGroupId: f.group, refresh: false)
            #expect(f.users.selectedUser?.id == f.namesake.id)
            #expect(CurrentUserIdentityStore.currentUserId(defaults: defaults) == nil)
            #expect(CurrentUserIdentityStore.currentUserName(defaults: defaults) == nil)
        }
    }

    @Test func confirmedPreferenceWritesAndPlanningDoNotMutateAnySharedDomainOrQueue() async throws {
        try await withPlanningFixture { f in
            var event = f.event
            event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
                kind: .established, term: event.termIdentity(), operationID: UUID(),
                memberID: event.proposerUserId, memberName: event.proposerName,
                changedAt: event.createdAt))
            f.nights.eventsByGroup[f.group] = [event]
            f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.accepted,
                event: event, userID: f.namesake.id)]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            let now = event.proposedStart.addingTimeInterval(-90_000)
            let admission = try MovieNightReminderReadLease(expectedEvent: event,
                context: f.movies.ratingWriteContext, memberID: f.member.id,
                movies: f.movies, users: f.users, nights: f.nights, groupName: "Unser Club")
            let facts = MovieNightReminderSourceFacts(event: event,
                responses: f.nights.responsesByGroup[f.group] ?? [],
                memberIDs: Set(f.users.users.map(\.id)), groupName: "Unser Club", memberName: f.member.name)
            let source = MovieNightReminderSource.available(facts)
            let preferences = MovieNightReminderPreferenceStore(persistence: MovieNightReminderMemoryPersistence())
            let before = try domainState(f)
            let durableBefore = try await f.local.loadConfirmed()

            let first = MovieNightReminderCommand(operationID: UUID(), key: admission.key, leadTime: .twoHours)
            let accepted = try await preferences.set(first, admission: admission, source: source, now: now)
            let plan = try await preferences.reconcile(sources: [admission.key: source], now: now)
            #expect(accepted.choiceID == first.operationID)
            #expect(plan.requests.count == 1)
            #expect(plan.requests.first?.payload.recipientID == f.member.id)
            #expect(plan.requests.first?.payload.recipientID != f.namesake.id)
            let changed = MovieNightReminderCommand(operationID: UUID(), key: admission.key, leadTime: .twentyFourHours)
            _ = try await preferences.set(changed, admission: admission, source: source, now: now)
            _ = try await preferences.reconcile(sources: [admission.key: source], now: now)
            let off = MovieNightReminderCommand(operationID: UUID(), key: admission.key, leadTime: .off)
            _ = try await preferences.set(off, admission: admission, source: source, now: now)
            let disabledPlan = try await preferences.reconcile(sources: [admission.key: source], now: now)

            #expect(disabledPlan.requests.isEmpty)
            #expect(try preferences.snapshot().first?.endReason == .disabled)
            #expect(try domainState(f) == before)
            let durableAfter = try await f.local.loadConfirmed()
            #expect(durableAfter == durableBefore)
            #expect(f.movieTransport.batches.isEmpty)
            #expect(f.nightTransport.batches == 0)
            #expect(admission.isCurrent)
        }
    }
}
