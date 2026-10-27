import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderAdmissionTests {
    private func lease(_ f: CompletionWorkflowFixture, event: MovieNightEvent,
                       groups: CloudKitGroupStore? = nil) throws -> MovieNightReminderReadLease {
        try MovieNightReminderReadLease(expectedEvent: event, context: f.movies.ratingWriteContext,
            memberID: f.users.selectedUser!.id, movies: f.movies, users: f.users,
            nights: f.nights, groups: groups, groupName: "Unser Club")
    }

    @Test func calendarAdapterRetainsTheOriginalUUIDAndLiveReadAdmission() throws {
        let calendar = try CalendarPresentationAdmission()
        let facts = MovieNightReminderSourceFacts(event: calendar.source.event, responses: [],
            memberIDs: [calendar.memberID], groupName: calendar.source.groupName, memberName: "Alex")
        var resolved: MovieNightReminderSourceFacts? = facts
        let admission = MovieNightReminderCalendarAdmission(calendar: calendar, currentFacts: { resolved })
        #expect(admission.key == MovieNightReminderKey(groupID: calendar.source.event.groupId,
            memberID: calendar.memberID, eventID: calendar.source.event.id))
        #expect(admission.source == calendar.source)
        #expect(admission.isCurrent)
        #expect(admission.matches(facts))
        let differentMembers = MovieNightReminderSourceFacts(event: facts.event, responses: facts.responses,
            memberIDs: [calendar.memberID, UUID()], groupName: facts.groupName, memberName: facts.memberName)
        #expect(!admission.matches(differentMembers))
        let differentResponses = MovieNightReminderSourceFacts(event: facts.event,
            responses: [MovieNightResponse(eventId: facts.event.id, userId: calendar.memberID,
                userName: facts.memberName, decision: .declined, respondedAt: facts.event.createdAt)],
            memberIDs: facts.memberIDs, groupName: facts.groupName, memberName: facts.memberName)
        #expect(!admission.matches(differentResponses))
        resolved = differentResponses
        #expect(!admission.matches(facts))
        resolved = nil
        #expect(!admission.matches(facts))
        resolved = facts
        calendar.invalidate()
        #expect(!admission.isCurrent)
        #expect(!admission.matches(facts))
    }

    @Test(arguments: ["proposal", "cancelled", "past", "declined"])
    func currentPersonalContextCanDisableAnUnplannableChoice(kind: String) async throws {
        try await withPlanningFixture { f in
            var event = f.event
            switch kind {
            case "cancelled": event.status = .cancelled
            case "past": event.proposedStart = event.createdAt.addingTimeInterval(-1)
            case "declined":
                f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.declined,
                    event: event, userID: f.member.id)]
            default: event.status = .open
            }
            f.nights.eventsByGroup[f.group] = [event]
            f.users.selectedUser = f.namesake
            let admission = try lease(f, event: event)
            #expect(admission.isCurrent)
            #expect(admission.key.memberID == f.namesake.id)
            #expect(admission.key.memberID != f.member.id)
            #expect(f.nights.planningPermits.isEmpty)
            #expect(f.nights.completionPermits.isEmpty)
        }
    }

    @Test(arguments: ["group", "profile", "members", "activation", "refresh", "loading", "response"])
    func aContextRoundTripDoesNotReviveOldPersonalEditRights(kind: String) async throws {
        try await withPlanningFixture { f in
            let admission = try lease(f, event: f.event)
            switch kind {
            case "group": f.activate("completion-other"); f.activate(f.group)
            case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
            case "members": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
            case "activation":
                let original = f.movies.ratingGroupActivationID
                f.movies.ratingGroupActivationID = UUID()
                f.nights.activate(context: f.movies.ratingWriteContext)
                f.movies.ratingGroupActivationID = original
                f.nights.activate(context: f.movies.ratingWriteContext)
            case "refresh": f.nights.invalidateRefreshSession()
            case "loading": f.nights.isLoaded = false; f.nights.isLoaded = true
            default:
                let original = f.nights.responsesByGroup[f.group]
                f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.accepted,
                    event: f.event, userID: f.member.id)]
                f.nights.responsesByGroup[f.group] = original
            }
            #expect(!admission.isCurrent)
            #expect(admission.isRetired)
        }
    }

    @Test(arguments: ["remove", "duplicate", "term", "note"])
    func sourceRoundTripRetiresTheOriginalEditAdmission(kind: String) async throws {
        try await withPlanningFixture { f in
            let admission = try lease(f, event: f.event)
            var changed = f.event
            switch kind {
            case "remove": f.nights.eventsByGroup[f.group] = []
            case "duplicate": f.nights.eventsByGroup[f.group] = [f.event, f.event]
            case "term":
                changed.proposedStart = changed.proposedStart.addingTimeInterval(600)
                f.nights.eventsByGroup[f.group] = [changed]
            default: changed.note = "Änderung"; f.nights.eventsByGroup[f.group] = [changed]
            }
            f.nights.eventsByGroup[f.group] = [f.event]
            #expect(!admission.isCurrent)
        }
    }

    @Test func missingOriginalSourceOrSelectedMembershipCannotAuthorizeAnEdit() async throws {
        try await withPlanningFixture { f in
            f.nights.eventsByGroup[f.group] = []
            #expect(throws: MovieNightCalendarError.invalidContext) { try lease(f, event: f.event) }
            f.nights.eventsByGroup[f.group] = [f.event]
            f.users.users = [f.namesake]
            #expect(throws: MovieNightCalendarError.invalidContext) { try lease(f, event: f.event) }
        }
    }

    @Test func suppliedFactsMustMatchTheOriginalCurrentSourceAndCompleteReadBasis() async throws {
        try await withPlanningFixture { f in
            let admission = try lease(f, event: f.event)
            let memberIDs = Set(f.users.users.map(\.id))
            let responses = f.nights.responsesByGroup[f.group] ?? []
            let current = MovieNightReminderSourceFacts(event: f.event, responses: responses,
                memberIDs: memberIDs, groupName: "Unser Club", memberName: f.member.name)
            #expect(admission.matches(current))
            let incompleteMembers = MovieNightReminderSourceFacts(event: f.event, responses: responses,
                memberIDs: [f.member.id], groupName: current.groupName, memberName: current.memberName)
            #expect(!admission.matches(incompleteMembers))
            let differentResponses = MovieNightReminderSourceFacts(event: f.event,
                responses: [try PlanningTestSupport.bound(.declined, event: f.event, userID: f.member.id)],
                memberIDs: memberIDs, groupName: current.groupName, memberName: current.memberName)
            #expect(!admission.matches(differentResponses))
            var changed = f.event
            changed.proposedStart = changed.proposedStart.addingTimeInterval(60)
            let differentTerm = MovieNightReminderSourceFacts(event: changed, responses: responses,
                memberIDs: memberIDs, groupName: current.groupName, memberName: current.memberName)
            #expect(!admission.matches(differentTerm))
            changed = f.event
            changed.note = "Nicht der zugelassene Quellstand"
            let differentEvent = MovieNightReminderSourceFacts(event: changed, responses: responses,
                memberIDs: memberIDs, groupName: current.groupName, memberName: current.memberName)
            #expect(!admission.matches(differentEvent))
            #expect(admission.isCurrent)
        }
    }

    @Test func temporaryDiscoveryIsNotConfirmedLossAndConfirmedDenialIsMonotone() async throws {
        try await withPlanningFixture { f in
            let groups = CloudKitGroupStore(defaults: f.resources.defaults,
                notificationCenter: NotificationCenter())
            let admission = try lease(f, event: f.event, groups: groups)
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
    func discoveryRoundTripsDoNotRestoreTheOriginalEditRights(kind: String) async throws {
        try await withPlanningFixture { f in
            let groups = CloudKitGroupStore(defaults: f.resources.defaults,
                notificationCenter: NotificationCenter())
            let admission = try lease(f, event: f.event, groups: groups)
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
}
