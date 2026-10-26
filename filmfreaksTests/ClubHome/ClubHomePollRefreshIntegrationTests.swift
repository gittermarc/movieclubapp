import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomePollRefreshIntegrationTests {
    @Test func boundHomeKeepsThePollReadProblemUntilThatReadActuallyRecovers() async throws {
        let fixture = try ClubHomeFocusStoreFixture()
        defer { fixture.cleanup() }
        try await fixture.prepare()
        let groupID = try #require(fixture.movies.currentGroupId)
        let context = fixture.movies.ratingWriteContext
        let events = fixture.nights.eventsByGroup[groupID]
        let schemaError = "Did not find record type: MovieNightPollBallot"

        fixture.nights.pollCloudReadByGroup[groupID] = .failed(message: schemaError, retryAfter: nil)
        try await dataSafetyEventually("Der fehlgeschlagene Pollread muss den gebundenen Club erklären.") {
            fixture.home.snapshot?.sourceState.refreshMessage == MovieNightPollCloudIssue.schemaMessage
                && !fixture.home.isBuilding
        }

        fixture.nights.lastCloudSyncErrorByGroup[groupID] = schemaError
        fixture.nights.markCloudSyncSuccess(forGroupId: groupID)
        let input = try #require(fixture.home.inputProvider?())
        await fixture.home.update(input).value
        #expect(fixture.home.snapshot?.sourceState.refreshMessage == MovieNightPollCloudIssue.schemaMessage)
        #expect(fixture.home.snapshot?.sourceState.isCollectionAvailable == true)

        fixture.nights.pollCloudReadByGroup[groupID] = .succeeded
        try await dataSafetyEventually("Erst der erfolgreiche Pollread darf den Hinweis entfernen.") {
            fixture.home.snapshot?.sourceState.refreshMessage == nil && !fixture.home.isBuilding
        }
        #expect(fixture.movies.ratingWriteContext == context)
        #expect(fixture.nights.eventsByGroup[groupID] == events)
        #expect(fixture.goalsCloud.calls == 0)
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
    }
}
