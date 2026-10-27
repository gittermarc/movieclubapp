import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightDomainIsolationTests {
    @Test func codecsAndPureRulesRunSynchronouslyOnAnIndependentActor() async throws {
        let probe = MovieNightDomainCodecProbe()
        try await probe.verify()
    }
}

/// The entire exercise is one synchronous actor turn. Moving a domain helper
/// back to MainActor must fail here instead of being hidden by an actor hop.
private actor MovieNightDomainCodecProbe {
    func verify() throws {
        self.assertIsolated()
        let f = try MovieNightDomainActorFixtures()
        try roundTrip(f.application)
        try roundTrip(f.datePlan)
        try roundTrip(f.filmPlan)
        try roundTrip(f.record)
        try roundTrip(f.filmPlan.claimedPoll)
        try roundTrip(f.ballot)
        try roundTrip(f.activity)
        try roundTrip(f.journal)

        let event = f.datePlan.resultEvent
        let term = try event.termIdentity()
        #expect(try event.planningState()?.term == term)
        #expect(term.startMilliseconds == 1_800_003_600_000)
        #expect(event.planningIssue == nil)
        #expect(f.response.answerContextIssue(groupID: event.groupId) == nil)
        #expect(f.response.answerContextIssue(groupID: "different-club") != nil)
        #expect(try event.schedulingState()?.term == term)
        #expect(event.explicitScheduling?.operationID == f.datePlan.operationID)
        #expect(event.hasExplicitScheduling)
        #expect(event.schedulingIssue == nil)
        #expect(f.activity.editDetails?.changedNote == true)
        #expect(f.activity.editVerb == "hat die Notiz geändert")
        #expect(f.activity.editSummary()?.contains("Notiz geändert") == true)

        try f.datePlan.validate()
        try f.filmPlan.validateFilm()
        try f.record.validate()
        try f.application.validate(plan: f.filmPlan)
        try f.filmPlan.validateTargetBaseline(event)
        try f.filmPlan.validateTargetBaseline(event, application: f.application)
        #expect(try !f.filmPlan.hasAppliedProof(event))
        let patched = try f.filmPlan.patchedTarget(event)
        #expect(patched == f.filmPlan.resultEvent)
        #expect(try f.filmPlan.hasAppliedProof(patched))
        #expect(try f.filmPlan.patchedTarget(patched) == patched)
        #expect(try patched.termIdentity() == term)
        #expect(patched.schedulingPayload == event.schedulingPayload)
        #expect(patched.note == event.note)
        #expect(patched.completionPayload == nil)
        #expect(try f.filmPlan.baseline.acceptsBallotBaseline(f.filmPlan.baseline))
    }

    private func roundTrip<Value: Codable & Equatable>(_ fixture: Value) throws {
        self.assertIsolated()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder = JSONDecoder()
        let data = try encoder.encode(fixture)
        let decoded = try decoder.decode(Value.self, from: data)
        #expect(decoded == fixture)
    }
}
