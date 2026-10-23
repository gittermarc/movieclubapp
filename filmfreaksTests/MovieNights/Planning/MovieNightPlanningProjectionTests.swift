import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningProjectionTests {
    @Test func homeCalendarAndDetailUseTheSameEffectiveMemberCountsIncludingRemovedMembers() async throws {
        let fixture = ClubHomeTestFixture()
        let other = User(name: "Weiteres Mitglied")
        let removed = User(name: "Nicht mehr dabei")
        let event = MovieNightEvent(groupId: "club", proposedStart: fixture.now.addingTimeInterval(3_600),
            createdAt: fixture.now, updatedAt: fixture.now, proposerUserId: fixture.member.id, proposerName: fixture.member.name)
        let a = try PlanningTestSupport.bound(.accepted, event: event, userID: fixture.member.id)
        let b = try PlanningTestSupport.bound(.declined, event: event, userID: other.id)
        let c = try PlanningTestSupport.bound(.accepted, event: event, userID: removed.id)
        let raw = [a, b, c]
        let shifted = try MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
            .apply(to: event, actorID: fixture.member.id)
        for current in [event, shifted] {
            let members: Set<UUID> = [fixture.member.id, other.id]
            let expected = MovieNightEffectiveResponses.counts(event: current, responses: raw, members: members)
            let input = fixture.input(events: [ClubHomeMovieNightInput(event: current)],
                responses: raw.map { ClubHomeMovieNightResponseInput(response: $0) },
                context: fixture.context(members: [fixture.member, other]))
            let snapshot = await Task.detached { ClubHomeSnapshotBuilder.build(input: input) }.value
            let next = try #require(snapshot.nextMovieNight)
            #expect(next.acceptedMemberCount == expected.accepted)
            #expect(next.currentMemberCount == members.count)
            let projectedStatus = MovieNightEffectiveResponses.status(event: current, responses: raw, members: members)
            #expect(next.effectiveStatus == projectedStatus)
            if current == shifted {
                #expect(next.ownResponse == .needsAnswer)
                #expect(snapshot.pendingResponseCount == 1)
                #expect(expected.accepted == 0)
                #expect(expected.declined == 0)
                #expect(expected.open == 2)
            } else {
                #expect(next.ownResponse == .accepted)
                #expect(expected.accepted == 1)
                #expect(expected.declined == 1)
            }
        }
        #expect(raw == [a, b, c])
    }

    @Test func automaticUnanimityRequiresCurrentAnswersAndNeverWritesAnEventOnRead() async throws {
        try await withPlanningFixture { f in
            let accepted = try PlanningTestSupport.bound(.accepted, event: f.event, userID: f.member.id)
            let other = try PlanningTestSupport.bound(.accepted, event: f.event, userID: f.namesake.id)
            f.nights.responsesByGroup[f.group] = [accepted, other]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            let url = await f.local.fileURLForTesting()
            let before = try Data(contentsOf: url)
            let members: Set<UUID> = [f.member.id, f.namesake.id]
            let originalStatus = MovieNightEffectiveResponses.status(event: f.event, responses: [accepted, other], members: members)
            #expect(originalStatus == .scheduled)
            let shifted = try MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(3_600))
                .apply(to: f.event, actorID: f.member.id)
            let shiftedStatus = MovieNightEffectiveResponses.status(event: shifted, responses: [accepted, other], members: members)
            #expect(shiftedStatus == .open)
            let bytesAfterRead = try Data(contentsOf: url)
            #expect(bytesAfterRead == before)
            let eventAfterRead = try f.currentPlanningEvent()
            #expect(eventAfterRead == f.event)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func aServerRevisionFromASlowerClockIsAppliedButAKnownOldEchoCannotUndoAnAcceptedRevision() async throws {
        try await withPlanningFixture { f in
            let local = MovieNightEventChange(baseline: f.event, note: .set("Unser angenommener Stand"))
            _ = await f.nights.apply(local, authority: f.planningAuthority())
            let saved = try f.currentPlanningEvent()
            let mergedOldEcho = f.nights.mergeEvents([f.event], deleted: [], groupId: f.group)
            #expect(mergedOldEcho)
            let eventAfterOldEcho = try f.currentPlanningEvent()
            #expect(eventAfterOldEcho == saved)
            let remote = try MovieNightEventChange(baseline: saved,
                proposedStart: saved.proposedStart.addingTimeInterval(3_600), requestedAt: saved.updatedAt.addingTimeInterval(-86_400))
                .apply(to: saved, actorID: f.member.id)
            let mergedRemoteRevision = f.nights.mergeEvents([remote], deleted: [], groupId: f.group)
            #expect(mergedRemoteRevision)
            let eventAfterRemoteRevision = try f.currentPlanningEvent()
            #expect(eventAfterRemoteRevision == remote)
        }
    }
}
