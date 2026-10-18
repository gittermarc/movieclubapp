import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyUIFixtureSelectionTests {
    @Test func aSessionIdentifierAloneCannotEnableAUIFixture() {
        let evidence = DataSafetyRuntimeEvidence(environment: [
            "TMC_APP_SHELL_UI_SESSION_ID": UUID().uuidString,
            "TMC_RATING_DRAFT_UI_SESSION_ID": UUID().uuidString
        ], arguments: ["filmfreaks"])
        #expect(DataSafetyUIFixtureSelection(evidence: evidence, processID: "process-one") == nil)
        #expect(DataSafetyRuntimeClassifier.decide(evidence).mode == .application)
    }

    @Test func duplicateFixtureArgumentsSelectOneRatingFixtureAndOneDefaultsSuite() throws {
        let ratingSession = "3A1859ED-796E-49EE-A805-2030B3605200"
        let evidence = DataSafetyRuntimeEvidence(environment: [
            "TMC_APP_SHELL_UI_SESSION_ID": "DD1D81B6-FDF4-4233-98FD-564BA0235727",
            "TMC_RATING_DRAFT_UI_SESSION_ID": ratingSession
        ], arguments: ["filmfreaks", "-app-shell-ui-test", "-rating-draft-ui-test"])
        let selection = try #require(DataSafetyUIFixtureSelection(evidence: evidence, processID: "process-one"))
        let policy = DataSafetyRuntimePolicy(initialEvidence: evidence, processID: "process-one")
        let snapshot = policy.snapshot(considering: evidence)

        #expect(selection.kind == .ratingDraft)
        #expect(selection.sessionID == ratingSession.lowercased())
        #expect(snapshot.uiFixture == selection)
        #expect(snapshot.storageScope == .ratingDraftFixture(sessionID: selection.sessionID))
        #expect(snapshot.defaultsSuiteName == selection.suiteName)
        #expect(snapshot.effectiveDecision.reason == .ratingDraftFixture)
    }

    @Test func missingEmptyAndInvalidSessionsFallBackToTheIsolatedProcess() throws {
        let cases = [
            ("-app-shell-ui-test", "TMC_APP_SHELL_UI_SESSION_ID"),
            ("-rating-draft-ui-test", "TMC_RATING_DRAFT_UI_SESSION_ID")
        ]
        for (argument, key) in cases {
            for environment in [[:], [key: ""], [key: "not-a-uuid"], [key: " "]] {
                let evidence = DataSafetyRuntimeEvidence(environment: environment, arguments: ["filmfreaks", argument])
                let first = try #require(DataSafetyUIFixtureSelection(evidence: evidence, processID: "process-one"))
                let second = try #require(DataSafetyUIFixtureSelection(evidence: evidence, processID: "process-two"))
                #expect(first.sessionID == "process-one")
                #expect(second.sessionID == "process-two")
                #expect(first.suiteName != second.suiteName)
                let policy = DataSafetyRuntimePolicy(initialEvidence: evidence, processID: "process-one")
                #expect(policy.snapshot(considering: evidence).defaultsSuiteName == first.suiteName)
            }
        }
    }
}
