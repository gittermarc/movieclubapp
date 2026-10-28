import Foundation
import Testing
@testable import filmfreaks

/// Real isolated domain publishers exercise the original-attempt lease. No
/// system notification, live files, CloudKit service or live environment runs.
@MainActor
struct MovieNightReminderOpeningSessionTests {
    @Test func sameNameProfileRoundTripCannotReviveOriginalAttempt() async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            #expect(session.check(.beforeResolution) == nil)
            #expect(f.member.name == f.namesake.name && f.member.id != f.namesake.id)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            #expect(session.isRetired)
            #expect(session.needsProfileSelection)
            #expect(session.check(.afterRefresh) != nil)
        }
    }

    @Test(arguments: [true, false])
    func savedTargetMappingMustHaveExactUUIDEvenWithMatchingName(useWrongUUID: Bool) async throws {
        try await withSession { f, fixture, origin in
            SelectedUserSelectionStore.setSelectedUser(groupId: f.group,
                userId: useWrongUUID ? f.namesake.id : nil, userName: f.member.name,
                defaults: f.resources.defaults)
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            #expect(f.users.selectedUser?.id == f.member.id)
            #expect(session.check(.beforeResolution) != nil)
            #expect(session.needsProfileSelection)
        }
    }

    @Test func savedTargetMappingRoundTripHasNewAuthorityEpoch() async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            #expect(session.check(.beforeResolution) == nil)
            SelectedUserSelectionStore.setSelectedUser(groupId: f.group, userId: f.namesake.id,
                userName: f.namesake.name, defaults: f.resources.defaults)
            SelectedUserSelectionStore.setSelectedUser(groupId: f.group, userId: f.member.id,
                userName: f.member.name, defaults: f.resources.defaults)
            #expect(f.users.selectedUser?.id == f.member.id)
            #expect(session.check(.beforeActivation) != nil)
            #expect(session.isRetired && session.needsProfileSelection)
        }
    }

    @Test func groupRoundTripCannotRebaseOriginalAttempt() async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            f.activate("completion-other")
            f.activate(f.group)
            #expect(session.isRetired)
            #expect(session.check(.beforeActivation) != nil)
        }
    }

    @Test func coordinatorActivationAloneMayAdoptExpectedEpochChanges() async throws {
        try await withSession { f, fixture, origin in
            f.activate("completion-other")
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            let activation = session.adoptingActivation {
                f.activate(f.group)
                return f.movies.ratingWriteContext
            }
            #expect(activation == f.movies.ratingWriteContext)
            #expect(!session.isRetired && !session.needsProfileSelection)
            #expect(session.check(.afterActivation) == nil)
            f.users.selectedUser = f.namesake
            #expect(session.isRetired)
        }
    }

    @Test func releasingWindowRetainsTheRetiredSessionAndExplicitRetryCreatesAnother() async throws {
        try await withSession { f, fixture, origin in
            let inbox = AppPushInbox(), firstWindow = UUID(), secondWindow = UUID()
            let request = try #require(inbox.enqueuePersonalReminder(origin))
            #expect(inbox.claim(windowID: firstWindow, isReady: true) == request)
            let original = try #require(inbox.reminderOpenings.session(for: request,
                movies: f.movies, users: f.users, nights: f.nights, owner: fixture.owner))
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            inbox.release(windowID: firstWindow)
            let reclaimed = try #require(inbox.claim(windowID: secondWindow, isReady: true))
            let reused = try #require(inbox.reminderOpenings.session(for: reclaimed,
                movies: f.movies, users: f.users, nights: f.nights, owner: fixture.owner))
            #expect(reused === original)
            #expect(reused.isRetired && reused.check(.beforeResolution) != nil)
            inbox.complete(requestID: reclaimed.id, windowID: secondWindow)
            let retry = inbox.retryPersonalReminder(origin)
            let fresh = try #require(inbox.reminderOpenings.session(for: retry,
                movies: f.movies, users: f.users, nights: f.nights, owner: fixture.owner))
            #expect(retry.id != request.id && fresh !== original)
            #expect(!fresh.isRetired && fresh.check(.beforeResolution) == nil)
            #expect(!inbox.deliveryPaused)
        }
    }

    @Test(arguments: ["removed", "term", "planning", "proposal", "declined"])
    func sourceRoundTripsCannotRestoreTheOriginalAttempt(kind: String) async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            #expect(session.check(.beforeResolution) == nil)
            var changed = fixture.event
            switch kind {
            case "removed": f.nights.eventsByGroup[f.group] = []
            case "term":
                changed.proposedStart = changed.proposedStart.addingTimeInterval(60)
                f.nights.eventsByGroup[f.group] = [changed]
            case "planning":
                changed.planningPayload = MovieNightPlanningPayload(cloudString: "broken")
                f.nights.eventsByGroup[f.group] = [changed]
            case "proposal":
                changed.schedulingPayload = nil
                changed.status = .open
                f.nights.eventsByGroup[f.group] = [changed]
            default:
                let answeredAt = fixture.now
                let bound = try MovieNightAnswerContext(operationID: UUID(), term: origin.payload.term,
                    userID: f.member.id, decision: .declined, respondedAt: answeredAt)
                let response = MovieNightResponse(eventId: fixture.event.id, userId: f.member.id,
                    userName: f.member.name, decision: .declined, respondedAt: answeredAt,
                    answerContextPayload: try MovieNightPlanningPayload(bound))
                f.nights.responsesByGroup[f.group] = [response]
            }
            f.nights.eventsByGroup[f.group] = [fixture.event]
            f.nights.responsesByGroup[f.group] = []
            #expect(session.isRetired)
            #expect(session.check(.afterRefresh) != nil)
        }
    }

    @Test(arguments: ["note", "title"])
    func messageRoundTripRetiresOriginalAttemptWithoutWaitingForReconciliation(field: String) async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            var changed = fixture.event
            if field == "note" { changed.note = "Zwischenzeitlich geänderte Nachricht" }
            else { changed.suggestedMovie?.title = "Zwischenzeitlich anderer Filmtitel" }
            f.nights.eventsByGroup[f.group] = [changed]
            f.nights.eventsByGroup[f.group] = [fixture.event]
            #expect(session.isRetired)
            #expect(session.check(.beforeActivation) == MovieNightReminderOpeningVerifier.obsoleteMessage)
        }
    }

    @Test func incompleteCachedRosterDoesNotRetirePreflightWithoutActualMemberBasis() async throws {
        try await withSession { f, fixture, origin in
            var automatic = fixture.event
            automatic.schedulingPayload = nil
            automatic.status = .scheduled
            f.nights.responsesByGroup[f.group] = f.users.users.map {
                MovieNightResponse(eventId: automatic.id, userId: $0.id, userName: $0.name,
                    decision: .accepted, respondedAt: fixture.now)
            }
            f.nights.eventsByGroup[f.group] = [automatic]
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            #expect(!session.isRetired)
            fixture.owner.memberBasis = nil
            f.users.users = []
            f.nights.eventsByGroup[f.group] = [automatic]
            #expect(!session.isRetired)
            #expect(session.check(.beforeActivation) == nil)
        }
    }

    @Test func nameOnlySelectionMetadataPreservesUUIDAuthorityAndAttempt() async throws {
        try await withSession { f, fixture, origin in
            let session = MovieNightReminderOpeningSession(origin: origin, movies: f.movies,
                users: f.users, nights: f.nights, owner: fixture.owner)
            let before = SelectedUserSelectionStore.selectionRevision(groupId: f.group, defaults: f.resources.defaults)
            var renamed = f.member
            renamed.name = "Aktualisierter Anzeigename"
            f.users.selectedUser = renamed
            let after = SelectedUserSelectionStore.selectionRevision(groupId: f.group, defaults: f.resources.defaults)
            #expect(before == after)
            #expect(f.users.selectedUser?.id == origin.payload.recipientID)
            #expect(!session.isRetired)
            #expect(session.check(.beforeActivation) == nil)
        }
    }

    private func withSession(_ body: @MainActor (CompletionWorkflowFixture, ReminderOwnerFixture,
        MovieNightReminderOpeningContext) async throws -> Void) async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let origin = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            try await body(f, fixture, origin)
        }
    }
}
