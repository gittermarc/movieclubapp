import Foundation
@testable import filmfreaks

@MainActor
enum PlanningTestSupport {
    static func bound(_ decision: MovieNightResponse.Decision, event: MovieNightEvent,
                      userID: UUID? = nil) throws -> MovieNightResponse {
        let actor = userID ?? event.proposerUserId
        let change = MovieNightAnswerChange(term: try event.termIdentity(), userID: actor, userName: "Mitglied",
            decision: decision, expectedResponse: nil, requestedAt: event.createdAt.addingTimeInterval(1.234))
        guard let response = try change.response(event: event, current: nil, actorID: actor) else {
            throw MovieNightPlanningError.storage
        }
        return response
    }

    static func record(_ change: MovieNightEventChange) throws -> MovieNightPlanningRecord {
        let actor = change.baseline.proposerUserId
        return try MovieNightPlanningRecord(schemaVersion: 1, command: .change(change), actorID: actor,
            activationID: UUID(), profileActivationID: UUID(), event: change.apply(to: change.baseline, actorID: actor),
            response: nil, activity: nil, cloudPending: true)
    }

    static func commit(_ change: MovieNightPlanningCommand, to persistence: MovieNightLocalPersistence,
                       actor: UUID) async throws -> MovieNightLocalPersistence.PlanningReceipt {
        try await persistence.commitPlanning(change, actorID: actor, activationID: UUID(),
            profileActivationID: UUID(), cloudPending: true, permit: MovieNightCompletionPermit())
    }
}

@MainActor
extension CompletionWorkflowFixture {
    func planningAuthority(nights target: MovieNightStore? = nil) -> MovieNightPlanningAuthority {
        MovieNightPlanningAuthority(movies: movies, users: users, nights: target ?? nights,
            authorization: { [control] _ in control.currentAuthorization() },
            verify: { [control] _ in try await control.verify() })
    }

    func currentPlanningEvent() throws -> MovieNightEvent {
        guard let value = nights.events(for: group).first(where: { $0.id == event.id }) else {
            throw MovieNightPlanningError.conflict
        }
        return value
    }

    func answerChange(_ decision: MovieNightResponse.Decision, displayed: MovieNightEvent? = nil) throws -> MovieNightAnswerChange {
        let event = try displayed ?? currentPlanningEvent()
        guard let user = users.selectedUser else { throw MovieNightPlanningError.invalidContext }
        return try MovieNightAnswerChange(term: event.termIdentity(), userID: user.id, userName: user.name,
            decision: decision, expectedResponse: nights.response(for: group, eventId: event.id, userId: user.id),
            requestedAt: control.instant)
    }
}

@MainActor
func withPlanningFixture(_ body: (CompletionWorkflowFixture) async throws -> Void) async throws {
    let fixture = try CompletionWorkflowFixture()
    do {
        try await fixture.seed()
        try await body(fixture)
        await fixture.cleanup()
    } catch {
        await fixture.cleanup()
        throw error
    }
}
