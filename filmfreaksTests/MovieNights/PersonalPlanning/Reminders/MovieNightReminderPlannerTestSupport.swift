import Foundation
@testable import filmfreaks

@MainActor
enum MovieNightReminderPlannerTestSupport {
    nonisolated static let now = Date(timeIntervalSince1970: 1_790_000_000)
    nonisolated static let member = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    nonisolated static let other = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!

    static func event(start: Date? = nil, group: String = "reminder-club", id: UUID = UUID()) -> MovieNightEvent {
        MovieNightEvent(id: id, groupId: group, proposedStart: start ?? now.addingTimeInterval(172_800),
            createdAt: now.addingTimeInterval(-60), updatedAt: now,
            proposerUserId: member, proposerName: "Alex")
    }

    static func established(_ event: MovieNightEvent) throws -> MovieNightEvent {
        var result = event
        result.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(kind: .established,
            term: result.termIdentity(), operationID: UUID(), memberID: member,
            memberName: "Alex", changedAt: now))
        return result
    }

    static func moved(_ event: MovieNightEvent, start: Date, revision: UUID = UUID()) throws -> MovieNightEvent {
        var result = event
        result.proposedStart = start
        result.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
            term: MovieNightTermIdentity(groupID: result.groupId, eventID: result.id,
                revisionID: revision, start: start), operationID: UUID()))
        return result
    }

    static func choice(_ event: MovieNightEvent, memberID: UUID = member,
                       lead: MovieNightReminderLeadTime = .thirtyMinutes) -> MovieNightReminderChoice {
        MovieNightReminderChoice(key: MovieNightReminderKey(groupID: event.groupId,
            memberID: memberID, eventID: event.id), choiceID: UUID(), leadTime: lead,
            generation: 1, memberName: "Alex", changedAt: now, endReason: nil, evidence: nil)
    }

    static func source(_ event: MovieNightEvent, responses: [MovieNightResponse] = [],
                       members: Set<UUID> = [member], name: String = "Alex") -> MovieNightReminderSource {
        .available(MovieNightReminderSourceFacts(event: event, responses: responses,
            memberIDs: members, groupName: "Unser Club", memberName: name))
    }

    static func plan(_ choice: MovieNightReminderChoice, source: MovieNightReminderSource,
                     at instant: Date = now) throws -> MovieNightReminderPlan {
        try MovieNightReminderPlanner(now: instant).plan(choices: [choice], sources: [choice.key: source])
    }
}
