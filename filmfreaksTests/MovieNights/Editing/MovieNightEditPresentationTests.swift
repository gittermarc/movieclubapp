import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditPresentationTests {
    @Test func oldAcceptanceIsNamedAsNeedingAnAnswerInTheExistingHomeProjection() throws {
        let f = ClubHomeTestFixture()
        let event = MovieNightEvent(groupId: "club", proposedStart: f.now.addingTimeInterval(3_600),
            proposerUserId: f.member.id, proposerName: f.member.name)
        let response = try PlanningTestSupport.bound(.accepted, event: event)
        let moved = try MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
            .apply(to: event, actorID: f.member.id)
        let input = f.input(events: [ClubHomeMovieNightInput(event: moved)],
            responses: [ClubHomeMovieNightResponseInput(response: response)])
        let snapshot = ClubHomeSnapshotBuilder.build(input: input)
        let night = try #require(snapshot.nextMovieNight)
        #expect(night.ownResponse == .needsAnswer)
        #expect(night.clubOwnResponseText.contains("Erneut antworten"))
        #expect(night.acceptedMemberCount == 0 && night.effectiveStatus == .open)
    }
}
