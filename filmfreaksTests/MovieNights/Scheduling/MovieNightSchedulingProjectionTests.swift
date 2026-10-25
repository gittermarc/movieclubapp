import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingProjectionTests {
    @Test func homeUsesTheSameExplicitStatusAndIndependentCountsAsDetailAndCalendar() async throws {
        let fixture = ClubHomeTestFixture()
        let others = (1...4).map { User(name: "Mitglied \($0)") }
        let members = [fixture.member] + others
        let event = MovieNightEvent(groupId: "club", proposedStart: fixture.now.addingTimeInterval(3_600),
            createdAt: fixture.now, updatedAt: fixture.now,
            proposerUserId: fixture.member.id, proposerName: fixture.member.name)
        var responses: [MovieNightResponse] = []
        for (index, member) in members.enumerated() {
            responses.append(try PlanningTestSupport.bound(index == 4 ? .declined : .accepted,
                event: event, userID: member.id))
        }
        let established = try MovieNightEventChange(baseline: event, scheduling: .establish,
            requestedAt: fixture.now).apply(to: event, actorID: fixture.member.id)
        for current in [event, established] {
            let input = fixture.input(events: [ClubHomeMovieNightInput(event: current)],
                responses: responses.map { ClubHomeMovieNightResponseInput(response: $0) },
                context: fixture.context(members: members))
            let snapshot = await Task.detached { ClubHomeSnapshotBuilder.build(input: input) }.value
            let home = try #require(snapshot.nextMovieNight)
            let expected = MovieNightEffectiveResponses.counts(event: current, responses: responses,
                members: Set(members.map(\.id)))
            let status = MovieNightEffectiveResponses.status(event: current, responses: responses,
                members: Set(members.map(\.id)))
            #expect(home.effectiveStatus == status)
            #expect(home.acceptedMemberCount == expected.accepted && home.declinedMemberCount == expected.declined)
            #expect(home.openMemberCount == expected.open)
            #expect(home.clubAcceptanceText == "4 dabei · 1 abgesagt · 0 offen")
            #expect(home.clubStatusText == (current.hasExplicitScheduling ? "Festgelegt" : "Vorschlag"))
            #expect(home.ownResponse == .accepted)
            #expect(home.event.schedulingPayload == current.schedulingPayload)
        }
        responses[0] = try PlanningTestSupport.bound(.declined, event: established, userID: fixture.member.id)
        let after = fixture.input(events: [ClubHomeMovieNightInput(event: established)],
            responses: responses.map { ClubHomeMovieNightResponseInput(response: $0) },
            context: fixture.context(members: members))
        let home = try #require(ClubHomeSnapshotBuilder.build(input: after).nextMovieNight)
        #expect(home.clubStatusText == "Festgelegt" && home.clubAcceptanceText == "3 dabei · 2 abgesagt · 0 offen")
        #expect(home.ownResponse == .declined)
    }

    @Test func unknownSchedulingIsVisibleAndPreservedInHomeInsteadOfPretendingToBeAutomatic() async throws {
        let fixture = ClubHomeTestFixture()
        var event = MovieNightEvent(groupId: "club", proposedStart: fixture.now.addingTimeInterval(3_600),
            proposerUserId: fixture.member.id, proposerName: fixture.member.name, status: .scheduled)
        let opaque = MovieNightPlanningPayload(cloudString: "{\"schemaVersion\":999,\"future\":true}")
        event.schedulingPayload = opaque
        let input = fixture.input(events: [ClubHomeMovieNightInput(event: event)])
        let home = try #require(ClubHomeSnapshotBuilder.build(input: input).nextMovieNight)
        #expect(home.clubStatusText == "Festlegung nicht lesbar")
        #expect(home.clubOwnResponseText == "Deine Antwort steht aus.")
        #expect(home.event.schedulingPayload == opaque && !home.event.planningEvent.hasExplicitScheduling)
    }
}
