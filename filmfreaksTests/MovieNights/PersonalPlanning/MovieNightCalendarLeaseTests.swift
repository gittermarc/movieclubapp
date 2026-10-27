import Combine
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarLeaseTests {
    private func scheduled(_ f: CompletionWorkflowFixture) throws -> MovieNightEvent {
        var event = f.event
        event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(kind: .established,
            term: event.termIdentity(), operationID: UUID(), memberID: event.proposerUserId,
            memberName: event.proposerName, changedAt: event.createdAt))
        f.nights.eventsByGroup[f.group] = [event]
        return event
    }

    private func lease(_ f: CompletionWorkflowFixture, event: MovieNightEvent,
                       groups: CloudKitGroupStore? = nil) throws -> MovieNightCalendarReadLease {
        try MovieNightCalendarReadLease(expectedEvent: event, context: f.movies.ratingWriteContext,
            memberID: f.users.selectedUser!.id, movies: f.movies, users: f.users, nights: f.nights,
            groups: groups, groupName: "Unser Club", now: { event.proposedStart.addingTimeInterval(-1) })
    }

    @Test func anySelectedActualMemberCanCopyWithoutProposerOrGroupWriteRights() async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            f.users.selectedUser = f.namesake
            let admission = try lease(f, event: event)
            #expect(admission.memberID != event.proposerUserId)
            #expect(admission.isCurrent)
            #expect(admission.source.event == event)
            #expect(f.nights.planningPermits.isEmpty)
            #expect(f.nights.completionPermits.isEmpty)
        }
    }

    @Test(arguments: ["group", "profile", "membership", "context", "activation", "refresh", "groupName", "userContext", "userGroup"])
    func contextRoundTripsPermanentlyRetireTheReadLease(kind: String) async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            let admission = try lease(f, event: event)
            var retired = false
            let observation = admission.retirement.sink { value in retired = retired || value }
            switch kind {
            case "group": f.activate("completion-other"); f.activate(f.group)
            case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
            case "membership": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
            case "context":
                let previous = f.movies.ratingGroupActivationID
                f.movies.ratingGroupActivationID = UUID()
                f.movies.ratingGroupActivationID = previous
            case "activation":
                let previous = f.movies.ratingGroupActivationID
                f.movies.ratingGroupActivationID = UUID()
                f.nights.activate(context: f.movies.ratingWriteContext)
                f.movies.ratingGroupActivationID = previous
                f.nights.activate(context: f.movies.ratingWriteContext)
            case "groupName":
                let original = f.movies.currentGroupName
                f.movies.currentGroupName = "Neuer Gruppenname"
                f.movies.currentGroupName = original
            case "userContext":
                let original = f.users.groupActivationID
                f.users.groupActivationID = UUID()
                f.users.groupActivationID = original
            case "userGroup":
                f.users.currentGroupId = "completion-other"
                f.users.currentGroupId = f.group
            default: f.nights.invalidateRefreshSession()
            }
            #expect(!admission.isCurrent)
            #expect(admission.isRetired)
            #expect(retired)
            withExtendedLifetime(observation) {}
        }
    }

    @Test(arguments: ["remove", "duplicate", "term", "note", "film", "cancel", "completion"])
    func sourceChangesAndReinsertionsNeverRestoreTheOriginalLease(kind: String) async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            let admission = try lease(f, event: event)
            var changed = event
            switch kind {
            case "remove": f.nights.eventsByGroup[f.group] = []
            case "duplicate": f.nights.eventsByGroup[f.group] = [event, event]
            case "term":
                changed.proposedStart = changed.proposedStart.addingTimeInterval(600)
                f.nights.eventsByGroup[f.group] = [changed]
            case "note": changed.note = "Neue Notiz"; f.nights.eventsByGroup[f.group] = [changed]
            case "film": changed.suggestedMovie = nil; f.nights.eventsByGroup[f.group] = [changed]
            case "cancel": changed.status = .cancelled; f.nights.eventsByGroup[f.group] = [changed]
            default:
                changed.completionPayload = MovieNightCompletionPayload(cloudString: "unknown")
                f.nights.eventsByGroup[f.group] = [changed]
            }
            f.nights.eventsByGroup[f.group] = [event]
            #expect(!admission.isCurrent)
            #expect(admission.isRetired)
        }
    }

    @Test func lossAndReturnOfAutomaticUnanimityRetiresTheLease() async throws {
        try await withPlanningFixture { f in
            let event = f.event
            let answers = try f.users.users.map { try PlanningTestSupport.bound(.accepted, event: event, userID: $0.id) }
            f.nights.responsesByGroup[f.group] = answers
            let admission = try lease(f, event: event)
            #expect(admission.isCurrent)
            f.nights.responsesByGroup[f.group] = []
            f.nights.responsesByGroup[f.group] = answers
            #expect(!admission.isCurrent)
        }
    }

    @Test func staleDisplayedEventAndMissingMembershipCannotCreateALease() async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            var changed = event
            changed.note = "Aktuellerer Stand"
            f.nights.eventsByGroup[f.group] = [changed]
            #expect(throws: MovieNightCalendarError.invalidContext) { try lease(f, event: event) }
            f.nights.eventsByGroup[f.group] = [event]
            f.users.users = [f.namesake]
            #expect(throws: MovieNightCalendarError.invalidContext) { try lease(f, event: event) }
        }
    }

    @Test func aTemporaryCloudFailureDoesNotRetireButConfirmedLossDoes() async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            let groups = CloudKitGroupStore(defaults: f.resources.defaults, notificationCenter: NotificationCenter())
            let admission = try lease(f, event: event, groups: groups)
            var temporary = groups.discovery
            temporary.phase = .failed
            temporary.account = .temporarilyUnavailable
            temporary.shared.rootProblems[f.group] = GroupDiscoveryFailure(kind: .temporary, message: "Offline")
            groups.discovery = temporary
            #expect(admission.isCurrent)
            var denied = temporary
            denied.shared.rootProblems[f.group] = GroupDiscoveryFailure(kind: .permissionDenied, message: "Entzogen")
            groups.discovery = denied
            groups.discovery = temporary
            #expect(!admission.isCurrent)
        }
    }

    @Test(arguments: ["runtime", "routing"])
    func accountAndRoutingRoundTripsCannotRevivePersonalReadRights(kind: String) async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            let groups = CloudKitGroupStore(defaults: f.resources.defaults, notificationCenter: NotificationCenter())
            let admission = try lease(f, event: event, groups: groups)
            let original = groups.discovery
            var changed = original
            changed.ticket = GroupDiscoveryTicket(requestID: UUID(),
                runtimeID: kind == "runtime" ? UUID() : original.ticket.runtimeID,
                contextRevision: kind == "routing" ? UUID() : original.ticket.contextRevision)
            groups.discovery = changed
            groups.discovery = original
            #expect(!admission.isCurrent)
        }
    }

    @Test func synchronousInvalidationSubscribersCannotReenterPublication() async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            let admission = try lease(f, event: event)
            var publications = 0
            let observation = admission.retirement.sink { retired in
                if retired {
                    publications += 1
                    admission.invalidate()
                }
            }
            admission.invalidate()
            #expect(publications == 1)
            #expect(!admission.isCurrent)
            withExtendedLifetime(observation) {}
        }
    }

    @Test func theFutureStartIsRecheckedAtEveryPresentationBoundary() async throws {
        try await withPlanningFixture { f in
            let event = try scheduled(f)
            var instant = event.proposedStart.addingTimeInterval(-1)
            let admission = try MovieNightCalendarReadLease(expectedEvent: event, context: f.movies.ratingWriteContext,
                memberID: f.member.id, movies: f.movies, users: f.users, nights: f.nights,
                now: { instant })
            #expect(admission.isCurrent)
            instant = event.proposedStart
            #expect(!admission.isCurrent)
            instant = event.proposedStart.addingTimeInterval(-1)
            #expect(!admission.isCurrent)
        }
    }

    @Test func modernGroupRequiresAValidOriginalRouteWithoutLegacyFallback() async throws {
        try await withPlanningFixture { f in
            let groupID = UUID().uuidString
            f.activate(groupID)
            f.users.users = [f.member, f.namesake]
            f.users.selectedUser = f.member
            var event = f.event
            event.groupId = groupID
            event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(kind: .established,
                term: event.termIdentity(), operationID: UUID(), memberID: event.proposerUserId,
                memberName: event.proposerName, changedAt: event.createdAt))
            f.nights.eventsByGroup[groupID] = [event]
            let notifications = NotificationCenter()
            let groups = CloudKitGroupStore(defaults: f.resources.defaults, notificationCenter: notifications)
            @MainActor func makeLease() throws -> MovieNightCalendarReadLease {
                try MovieNightCalendarReadLease(expectedEvent: event, context: f.movies.ratingWriteContext,
                    memberID: f.member.id, movies: f.movies, users: f.users, nights: f.nights,
                    groups: groups, now: { event.proposedStart.addingTimeInterval(-1) })
            }
            #expect(throws: MovieNightCalendarError.invalidContext) { try makeLease() }
            let invalid = GroupContext(id: groupID, name: "Club", scope: .shared,
                zoneName: "wrong-zone", ownerName: "owner")
            GroupContextStore.upsert(invalid, defaults: f.resources.defaults, notificationCenter: notifications)
            #expect(throws: MovieNightCalendarError.invalidContext) { try makeLease() }
            let valid = GroupContext(id: groupID, name: "Club", scope: .shared,
                zoneName: "group.\(groupID)", ownerName: "owner")
            GroupContextStore.upsert(valid, defaults: f.resources.defaults, notificationCenter: notifications)
            let admission = try makeLease()
            #expect(admission.isCurrent)
            GroupContextStore.remove(groupId: groupID, defaults: f.resources.defaults, notificationCenter: notifications)
            GroupContextStore.upsert(valid, defaults: f.resources.defaults, notificationCenter: notifications)
            #expect(!admission.isCurrent)
        }
    }
}
