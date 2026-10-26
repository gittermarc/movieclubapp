import Foundation
import Testing
@testable import filmfreaks

struct MovieNightPollStatusProjectionTests {
    @Test func missingBallotSchemaIsOneExplainedNoticeInsteadOfThreeRawFailures() {
        let message = "Did not find record type: MovieNightPollBallot"
        let server = "<CKError 0x123: Unknown Item; server message = \"\(message)\"; uuid = private-id; container ID = private-container>"
        let notices = MovieNightPollStatusProjection.project(issue: message,
            read: .failed(message: message, retryAfter: nil), syncError: server,
            useCloud: true, hasUnreadableData: false)

        #expect(notices.count == 1)
        #expect(notices.first?.id == "cloud")
        #expect(notices.first?.title == "Abstimmungen in iCloud noch nicht verfügbar")
        #expect(notices.first?.detail.contains("bleiben erhalten") == true)
        #expect(notices.first?.detail.contains("MovieNightPollBallot") == false)
        #expect(notices.first?.detail.contains("CKError") == false)
        #expect(notices.first?.detail.contains("private-id") == false)
        #expect(notices.first?.detail.contains("private-container") == false)
    }

    @Test func alreadyMappedSchemaFailureRetainsItsSpecificRecoveryNotice() {
        let notices = MovieNightPollStatusProjection.project(issue: nil,
            read: .failed(message: MovieNightPollCloudIssue.schemaMessage, retryAfter: nil), syncError: nil,
            useCloud: true, hasUnreadableData: false)

        #expect(notices.count == 1)
        #expect(notices.first?.title == "Abstimmungen in iCloud noch nicht verfügbar")
        #expect(notices.first?.detail == MovieNightPollCloudIssue.schemaMessage)
    }

    @Test func quarantinedDataRemainsVisibleBesideACloudSchemaFailure() {
        let message = "Did not find record type: MovieNightPollBallot"
        let notices = MovieNightPollStatusProjection.project(issue: message,
            read: .failed(message: message, retryAfter: nil), syncError: message,
            useCloud: true, hasUnreadableData: true)

        #expect(notices.map(\.id) == ["data", "cloud"])
        #expect(notices.first?.title == "Abstimmungsdaten prüfen")
        #expect(notices.first?.detail.contains("Lesbare Abstimmungen und Antworten bleiben erhalten") == true)
    }

    @Test(arguments: ["permission failure", "network unavailable"])
    func distinctWriteFailureRemainsVisibleBesideSchemaReadFailure(syncFailure: String) {
        let message = "Did not find record type: MovieNightPollBallot"
        let notices = MovieNightPollStatusProjection.project(issue: message,
            read: .failed(message: message, retryAfter: nil), syncError: syncFailure,
            useCloud: true, hasUnreadableData: false)
        let expectedWriteDetail = MovieNightPollCloudIssue.displayMessage(for: syncFailure)

        #expect(notices.count == 1)
        #expect(notices.first?.title == "iCloud-Aktualisierung fehlgeschlagen")
        #expect(notices.first?.detail.contains(MovieNightPollCloudIssue.schemaMessage) == true)
        #expect(notices.first?.detail.contains(expectedWriteDetail) == true)
        #expect(notices.first?.detail.contains("MovieNightPollBallot") == false)
    }

    @Test func ordinaryRepeatedReadAndSyncFailureIsOneSafeCloudNotice() {
        let message = "<CKError 0x456: server failed; uuid = private-id>"
        let notices = MovieNightPollStatusProjection.project(issue: message,
            read: .failed(message: message, retryAfter: nil), syncError: message,
            useCloud: true, hasUnreadableData: false)

        #expect(notices.count == 1)
        #expect(notices.first?.title == "iCloud-Aktualisierung fehlgeschlagen")
        #expect(notices.first?.detail.contains("Gespeicherte Daten bleiben erhalten") == true)
        #expect(notices.first?.detail.contains("CKError") == false)
        #expect(notices.first?.detail.contains("private-id") == false)
    }

    @Test func localDataFailureAndUnconfirmedReadAreIndependentStates() {
        let local = MovieNightPollStatusProjection.project(issue: "Unlesbare Daten",
            read: .succeeded, syncError: nil, useCloud: true, hasUnreadableData: true)
        let unconfirmed = MovieNightPollStatusProjection.project(issue: nil,
            read: nil, syncError: nil, useCloud: true, hasUnreadableData: false)
        let successful = MovieNightPollStatusProjection.project(issue: nil,
            read: .succeeded, syncError: nil, useCloud: true, hasUnreadableData: false)
        let localOnly = MovieNightPollStatusProjection.project(issue: nil,
            read: nil, syncError: nil, useCloud: false, hasUnreadableData: false)

        #expect(local.map(\.id) == ["data"])
        #expect(unconfirmed.first?.title == "Cloudstand noch nicht bestätigt")
        #expect(successful.isEmpty)
        #expect(localOnly.isEmpty)
    }
}
