import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollFinalizationCompatibilityTests {
    @Test(arguments: ["planVersion", "decisionVersion", "unknownDecision", "unknownMovieRef",
        "applicationVersion", "unknownApplication"])
    func futureFilmRecoveryDataCannotBeRewrittenAsKnownEmptyContent(kind: String) async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            if kind == "applicationVersion" || kind == "unknownApplication" {
                _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
                let application = MovieNightFilmPollApplication(eventBaseline: f.event,
                    authorizedAt: PollTestSupport.now, actorID: f.member.id)
                _ = try await f.local.stageFilmApplication(plan, application: application,
                    permit: MovieNightCompletionPermit())
            }
            let url = await f.local.fileURLForTesting()
            let original = try Data(contentsOf: url)
            let json = try JSONSerialization.jsonObject(with: original)
            var snapshot = try #require(json as? [String: Any])
            var records = try #require(snapshot["pollFinalizations"] as? [[String: Any]])
            var storedPlan = try #require(records[0]["plan"] as? [String: Any])
            var decision = try #require(storedPlan["filmDecision"] as? [String: Any])
            switch kind {
            case "planVersion": storedPlan["schemaVersion"] = 988
            case "decisionVersion": decision["schemaVersion"] = 988
            case "unknownDecision": decision["futureDecisionEvidence"] = ["mustKeep": true]
            case "applicationVersion", "unknownApplication":
                var application = try #require(records[0]["pendingFilmApplication"] as? [String: Any])
                if kind == "applicationVersion" { application["schemaVersion"] = 988 }
                else { application["futureAuthorizationEvidence"] = ["mustKeep": true] }
                records[0]["pendingFilmApplication"] = application
            default:
                var selected = try #require(decision["selectedMovie"] as? [String: Any])
                selected["futureMovieIdentity"] = "preserve"
                decision["selectedMovie"] = selected
            }
            storedPlan["filmDecision"] = decision
            records[0]["plan"] = storedPlan
            snapshot["pollFinalizations"] = records
            let unknown = try JSONSerialization.data(withJSONObject: snapshot, options: [.sortedKeys])
            try unknown.write(to: url)
            await #expect(throws: (any Error).self) { _ = try await f.local.loadConfirmed() }
            let afterRead = try Data(contentsOf: url)
            #expect(afterRead == unknown)
            await #expect(throws: (any Error).self) {
                _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            }
            let afterWriteAttempt = try Data(contentsOf: url)
            #expect(afterWriteAttempt == unknown)
        }
    }

    @Test func legacyPlanningReceiptStillRequiresItsExactOriginalSchemaOneResult() throws {
        var baseline = FilmPollModelSupport.event()
        baseline.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
            term: baseline.termIdentity(), operationID: UUID()))
        let change = MovieNightEventChange(baseline: baseline,
            note: .set("Ursprünglicher bestätigter Text"), requestedAt: FilmPollModelSupport.now)
        var legacyResult = try change.apply(to: baseline, actorID: baseline.proposerUserId)
        legacyResult.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
            term: legacyResult.termIdentity(), operationID: change.operationID))
        let receipt = MovieNightPlanningRecord(schemaVersion: 1, command: .change(change),
            actorID: baseline.proposerUserId, activationID: UUID(), profileActivationID: UUID(),
            event: legacyResult, response: nil, activity: nil, cloudPending: true)
        try receipt.validate()
        let data = try JSONEncoder().encode(receipt)
        let decoded = try JSONDecoder().decode(MovieNightPlanningRecord.self, from: data)
        try decoded.validate()
        #expect(decoded == receipt)
        var changed = legacyResult
        changed.note = "Darf nicht als derselbe ursprüngliche Auftrag gelten"
        let forged = MovieNightPlanningRecord(schemaVersion: 1, command: .change(change),
            actorID: baseline.proposerUserId, activationID: receipt.activationID,
            profileActivationID: receipt.profileActivationID, event: changed,
            response: nil, activity: nil, cloudPending: true)
        #expect(throws: MovieNightPlanningError.unreadable) { try forged.validate() }
    }

    @Test func schemaOnePlanningPayloadCannotSmuggleUnknownNullFields() throws {
        let event = FilmPollModelSupport.event()
        let state = try MovieNightPlanningState(term: event.termIdentity(), operationID: UUID())
        let data = try JSONEncoder().encode(state)
        let json = try JSONSerialization.jsonObject(with: data)
        var object = try #require(json as? [String: Any])
        object["movieRevisionID"] = NSNull()
        let unknown = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        let payload = MovieNightPlanningPayload(cloudString: String(decoding: unknown, as: UTF8.self))
        #expect(throws: MovieNightPlanningError.unreadable) { _ = try MovieNightPlanningState.value(payload) }
    }
}
