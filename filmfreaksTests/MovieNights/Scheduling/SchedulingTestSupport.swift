import Foundation
@testable import filmfreaks

@MainActor
enum SchedulingTestSupport {
    static let members: Set<UUID> = Set((1...5).map {
        UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", $0))!
    })

    static func establish(_ event: MovieNightEvent, operationID: UUID = UUID()) throws -> MovieNightEvent {
        try MovieNightEventChange(operationID: operationID, baseline: event, scheduling: .establish,
            requestedAt: event.updatedAt.addingTimeInterval(10))
            .apply(to: event, actorID: event.proposerUserId)
    }

    static func responses(_ event: MovieNightEvent, declined: Set<UUID> = []) throws -> [MovieNightResponse] {
        try members.sorted { $0.uuidString < $1.uuidString }.map { member in
            try PlanningTestSupport.bound(declined.contains(member) ? .declined : .accepted,
                event: event, userID: member)
        }
    }

    static func status(_ event: MovieNightEvent, responses: [MovieNightResponse],
                       members: Set<UUID> = SchedulingTestSupport.members) -> MovieNightEvent.Status {
        MovieNightEffectiveResponses.status(event: event, responses: responses, members: members)
    }

    static func command(_ event: MovieNightEvent, action: MovieNightSchedulingAction = .establish) -> MovieNightEventChange {
        MovieNightEventChange(baseline: event, scheduling: action,
            requestedAt: event.updatedAt.addingTimeInterval(10))
    }

    static func record(_ snapshot: MovieNightLocalPersistence.Snapshot,
                       operationID: UUID) -> MovieNightPlanningRecord? {
        for record in snapshot.planningRecords where record.id == operationID { return record }
        return nil
    }
}
