import Foundation
import Testing
@testable import filmfreaks

struct ClubHomePollRefreshMessageTests {
    @Test func missingBallotSchemaExplainsTheIncompleteRefresh() {
        let message = ClubHomeRefreshMessage.project(movieIssue: nil, memberIssue: nil,
            movieNightIssue: "Did not find record type: MovieNightPollBallot", pollRead: nil)
        #expect(message == MovieNightPollCloudIssue.schemaMessage)
    }

    @Test func successfulWriteDoesNotHideTheFailedRequiredRead() {
        let failedRead = DomainRefreshResult.failed(message: "Did not find record type: MovieNightPollBallot", retryAfter: nil)
        let message = ClubHomeRefreshMessage.project(movieIssue: nil, memberIssue: nil,
            movieNightIssue: nil, pollRead: failedRead)
        #expect(message == MovieNightPollCloudIssue.schemaMessage)
        #expect(!failedRead.isSuccessful)
    }

    @Test func anotherFailureRemainsVisibleAlongsideMissingSchema() {
        let message = ClubHomeRefreshMessage.project(movieIssue: "Network unavailable", memberIssue: nil,
            movieNightIssue: "Did not find record type: MovieNightPollBallot", pollRead: nil)
        #expect(message?.contains(MovieNightPollCloudIssue.schemaMessage) == true)
        #expect(message?.contains("Weitere Inhalte") == true)
    }

    @Test func confirmedRecoveryClearsTheNotice() {
        let message = ClubHomeRefreshMessage.project(movieIssue: nil, memberIssue: nil,
            movieNightIssue: nil, pollRead: .succeeded)
        #expect(message == nil)
    }

    @Test func ordinaryFailureStillReportsIncompleteData() {
        let message = ClubHomeRefreshMessage.project(movieIssue: nil, memberIssue: "Offline",
            movieNightIssue: nil, pollRead: .succeeded)
        #expect(message?.contains("Aktualisierung ist noch nicht vollständig") == true)
        #expect(message?.contains("eingerichtet") == false)
    }
}
