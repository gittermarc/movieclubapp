import Foundation
import Testing
@testable import filmfreaks

struct MovieNightPollCloudIssueTests {
    @Test(arguments: [
        "Did not find record type: MovieNightPollBallot",
        "Did not find record type: MovieNightPoll",
        "Field 'groupId' is not marked queryable",
        "<CKError: Unknown Item; server message = Did not find record type: MovieNightPollBallot; uuid = diagnostic>",
        MovieNightPollCloudIssue.schemaMessage
    ])
    func missingPollSchemaHasOneActionableMessage(message: String) {
        #expect(MovieNightPollCloudIssue.schemaIsMissing(in: message))
        #expect(MovieNightPollCloudIssue.displayMessage(for: message) == MovieNightPollCloudIssue.schemaMessage)
    }

    @Test(arguments: [
        "Unknown Item",
        "Did not find record type: Movie",
        "Network unavailable",
        "Permission failure",
        "The operation could not be completed"
    ])
    func unrelatedFailureDoesNotClaimMissingPollSchema(message: String) {
        #expect(!MovieNightPollCloudIssue.schemaIsMissing(in: message))
    }

    @Test func cloudDiagnosticsDoNotLeakIntoUserMessage() {
        let raw = "<CKError 0x123; server message = temporary; op = operation-secret; container ID = private-container>"
        let message = MovieNightPollCloudIssue.displayMessage(for: raw)
        #expect(!message.contains("CKError"))
        #expect(!message.contains("operation-secret"))
        #expect(!message.contains("private-container"))
        #expect(message.contains("Gespeicherte Daten bleiben erhalten"))
    }

    @Test func networkAndPermissionProblemsRemainDifferent() {
        let network = MovieNightPollCloudIssue.displayMessage(for: "Network unavailable")
        let permission = MovieNightPollCloudIssue.displayMessage(for: "Permission failure")
        #expect(network != permission)
        #expect(network.contains("Verbindung"))
        #expect(permission.contains("Berechtigung"))
    }
}
