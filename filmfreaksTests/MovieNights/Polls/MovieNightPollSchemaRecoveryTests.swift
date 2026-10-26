import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollSchemaRecoveryTests {
    @Test func missingSchemaRetainsSavedPollAndOnlyACompleteRetryCommitsBackfillAndToken() async throws {
        try await withPollReadFixture { f, reader in
            let command = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Bereits gespeichert", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_001_500)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            let receipt = try await f.local.commitPoll(command, actorID: f.member.id,
                activationID: f.movies.ratingWriteContext.activationID,
                profileActivationID: f.users.groupActivationID, cloudPending: false,
                permit: MovieNightCompletionPermit(), now: PollTestSupport.now)
            let poll = try #require(receipt.record?.poll)
            f.nights.adoptPollSnapshot(receipt.snapshot)
            let missing = MovieNightPollCloudProblem(kind: .unavailable,
                message: "Did not find record type: MovieNightPollBallot")
            reader.backfillFailure = missing
            reader.deltaRead = .failed(missing)
            let context = f.movies.ratingWriteContext
            let key = MovieNightPollBackfill.key(groupID: f.group, defaults: f.resources.defaults)

            let failed = await f.nights.refreshFromCloudResult(context: context)

            guard case .failed = failed else {
                Issue.record("Missing poll schema must remain a failed domain refresh")
                return
            }
            #expect(reader.tokenAcknowledgements == 0)
            #expect(f.nights.eventCloudReadByGroup[f.group] == .succeeded)
            #expect(f.nights.pollCloudReadByGroup[f.group]?.isSuccessful == false)
            #expect(f.nights.pollIssuesByGroup[f.group] != nil)
            #expect(f.nights.lastCloudSyncErrorByGroup[f.group] != nil)
            #expect(f.nights.pollsByGroup[f.group] == [poll])
            let preserved = try await f.local.loadConfirmed()
            #expect(preserved.pollsByGroup[f.group] == [poll])
            #expect(preserved.pollBackfillVersions[key] == nil)
            #expect(preserved.pollRecords.first?.id == command.id)
            #expect(preserved.pollRecords.first?.cloudPending == false)

            reader.backfillFailure = nil
            reader.backfill.polls = [poll]
            reader.deltaRead = .complete(.init())

            let recovered = await f.nights.refreshFromCloudResult(context: context)

            #expect(recovered == .succeeded)
            #expect(reader.backfillRequests == 2)
            #expect(reader.deltaRequests == 2)
            #expect(reader.tokenAcknowledgements == 1)
            #expect(f.nights.pollCloudReadByGroup[f.group] == .succeeded)
            #expect(f.nights.pollIssuesByGroup[f.group] == nil)
            #expect(f.nights.lastCloudSyncErrorByGroup[f.group] == nil)
            #expect(f.nights.pollsByGroup[f.group] == [poll])
            let confirmed = try await f.local.loadConfirmed()
            #expect(confirmed.pollsByGroup[f.group] == [poll])
            #expect(confirmed.pollBackfillVersions[key] == MovieNightPollBackfill.version)
            #expect(confirmed.pollRecords.first?.id == command.id)
            #expect(confirmed.eventsByGroup[f.group] == preserved.eventsByGroup[f.group])
        }
    }
}
