import Foundation
import Testing
@testable import filmfreaks

extension ReminderJourneyProcess {
    func authority() -> MovieNightPlanningAuthority {
        MovieNightPlanningAuthority(movies: movies, users: users, nights: nights,
            authorization: { [groups] in MovieNightCompletionLiveAccess.ticket(context: $0, groups: groups) },
            verify: { [groups] context in
                let id = try #require(context.groupId)
                _ = try await groups.resolveAccessiblePushGroup(id)
            })
    }

    func scheduleEvent(group: GroupContext, member: User, now: Date) async throws -> MovieNightEvent {
        let proposed = nights.proposeEvent(groupId: group.id, proposedStart: now.addingTimeInterval(90_000),
            proposerUserId: member.id, proposerName: member.name)
        await nights.flushPendingPersistence()
        let result = await refresh.request(reason: .startup, context: movies.ratingWriteContext)
        try #require(result.isSuccessful)
        #expect(members.requests == [group.id])
        #expect(nightReader.changesRequests == [group.id])
        let current = try #require(nights.events(for: group.id).first { $0.id == proposed.id })
        let change = MovieNightEventChange(baseline: current, scheduling: .establish, requestedAt: now)
        let outcome = await nights.establish(change, authority: authority())
        try #require(outcome == .confirmed(change.operationID))
        let established = try #require(nights.events(for: group.id).first { $0.id == proposed.id })
        try #require(established.hasExplicitScheduling)
        return established
    }

    func chooseReminder(event: MovieNightEvent, member: User,
                        client: MovieNightReminderSystemFake) async throws -> MovieNightReminderRequest {
        await owner.reconciler.waitUntilIdle()
        #expect(client.addCount == 0)
        let before = try owner.preferences.snapshot()
        #expect(before.isEmpty)
        let lease = try MovieNightReminderReadLease(expectedEvent: event, context: movies.ratingWriteContext,
            memberID: member.id, movies: movies, users: users, nights: nights, groups: groups)
        let editor = try MovieNightReminderEditorModel(admission: lease,
            services: .live(owner: owner, permissions: permissions))
        try #require(editor.activationIssue == nil)
        #expect(editor.selection == .off)
        client.holdNextAdd = true
        defer { client.finishAdd() }
        editor.setSelection(.twoHours)
        await editor.save()
        let choice = try #require(editor.savedChoice)
        try #require(choice.key == lease.key && choice.leadTime == .twoHours)
        try await dataSafetyEventually("Der Systemclient muss den ausdrücklichen Auftrag erhalten.") {
            client.addCount == 1 && client.activeMutations == 1
        }
        let trust = try owner.ledger.read()
        #expect(trust.validatedKeys == [lease.key])
        let checkpoint = try #require(trust.checkpoints.first)
        #expect(checkpoint.key == lease.key && checkpoint.choiceID == choice.choiceID)
        let term = try event.termIdentity()
        #expect(checkpoint.evidence.term == term)
        #expect(checkpoint.evidence.state == .ready)
        let beforeReturn = try owner.openingReceipts.snapshot()
        #expect(beforeReturn.isEmpty)
        #expect(client.pendingValues.isEmpty)
        client.finishAdd()
        await owner.reconciler.waitUntilIdle()

        let accepted = try #require(client.pendingValues.values.first?.request)
        #expect(client.addCount == 1 && client.pendingValues.count == 1)
        #expect(accepted.fireDate == event.proposedStart.addingTimeInterval(-7_200))
        #expect(accepted.payload.key == lease.key && accepted.payload.choiceID == choice.choiceID)
        #expect(accepted.payload.term == checkpoint.evidence.term)
        #expect(owner.reconciler.state.confirmedPending == [accepted])
        let receipts = try owner.openingReceipts.snapshot()
        #expect(receipts == owner.reconciler.state.successfulAdds)
        if client.loseAddAcknowledgement {
            #expect(receipts.isEmpty)
            return accepted
        }
        #expect(receipts.count == 1)
        #expect(receipts.first?.requestID == accepted.id && receipts.first?.payload == accepted.payload)
        #expect(receipts.first?.matches(choice) == true)
        return accepted
    }
}
