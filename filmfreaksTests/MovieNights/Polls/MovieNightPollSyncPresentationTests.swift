import Combine
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollSyncPresentationTests {
    @Test func acceptedPendingSurvivesSyncFailureAndRestartThenACKPublishesItsConfirmedReceipt() async throws {
        try await withPlanningFixture { f in
            let command = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Zwei Termine", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_001_500)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            let receipt = try await f.local.commitPoll(command, actorID: f.member.id,
                activationID: f.movies.ratingWriteContext.activationID,
                profileActivationID: f.users.groupActivationID, cloudPending: true,
                permit: MovieNightCompletionPermit(), now: PollTestSupport.now)
            f.nights.adoptPollSnapshot(receipt.snapshot)
            let pending = f.nights.pollSyncMessage(groupID: f.group, pollID: command.pollID)
            #expect(pending?.contains("lokal dauerhaft gespeichert") == true)
            #expect(pending?.contains("ausstehend") == true)
            f.nights.lastCloudSyncErrorByGroup[f.group] = "Isolierter Serverfehler"
            let failed = f.nights.pollSyncMessage(groupID: f.group, pollID: command.pollID)
            #expect(failed?.contains("Synchronisierung fehlgeschlagen") == true)
            #expect(failed?.contains("lokal dauerhaft gespeichert") == true)
            #expect(failed?.contains("Isolierter Serverfehler") == false)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollsByGroup[f.group]?.first?.id == command.pollID)
            #expect(stored.pollRecords.first?.cloudPending == true)

            let restarted = MovieNightStore(useCloud: false, persistence: f.local,
                defaults: f.resources.defaults, contextProvider: { f.movies.ratingWriteContext })
            await restarted.initialLoadTask?.value
            restarted.activate(context: f.movies.ratingWriteContext)
            #expect(restarted.pollSyncMessage(groupID: f.group, pollID: command.pollID)?.contains("ausstehend") == true)
            var notifications = 0
            let observer = restarted.$pollRecords.dropFirst().sink { _ in notifications += 1 }
            restarted.acknowledgePolls(groupID: f.group, operationIDs: [command.id])
            await restarted.flushPendingPersistence()
            #expect(notifications > 0)
            #expect(restarted.pollSyncMessage(groupID: f.group, pollID: command.pollID) == "Gespeichert.")
            let acknowledged = try await f.local.loadConfirmed()
            #expect(acknowledged.pollRecords.first?.cloudPending == false)
            #expect(acknowledged.pollsByGroup == stored.pollsByGroup)
            withExtendedLifetime(observer) {}
        }
    }

    @Test func ownAnswerSyncNeverUsesAnotherMembersReceiptOrOtherGroup() async throws {
        try await withPlanningFixture { f in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            let option = try poll.dateContent().options[0]
            let command = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: option.id, decision: .maybe)], now: PollTestSupport.now)
            guard case .ballot(_, _, let ballot) = command.mutation else {
                Issue.record("Expected an own ballot command")
                return
            }
            f.nights.pollRecords = [.init(command: command, actorID: f.member.id,
                activationID: f.movies.ratingWriteContext.activationID,
                profileActivationID: f.users.groupActivationID, poll: nil, ballot: ballot, cloudPending: true)]
            #expect(f.nights.pollSyncMessage(groupID: f.group, pollID: poll.id,
                memberID: f.member.id)?.contains("Deine Antwort") == true)
            #expect(f.nights.pollSyncMessage(groupID: f.group, pollID: poll.id, memberID: f.namesake.id) == nil)
            #expect(f.nights.pollSyncMessage(groupID: "andere-gruppe", pollID: poll.id) == nil)
        }
    }
}
