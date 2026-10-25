import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollRefreshTests {
    @Test func advancedZoneTokenStillRunsOneCompleteVersionedBackfillBeforeDeltaAcknowledgement() async throws {
        try await withPollReadFixture { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            let context = f.movies.ratingWriteContext
            let first = await f.nights.refreshFromCloudResult(context: context)
            #expect(first == .succeeded)
            #expect(reader.deltaRequests == 1)
            #expect(reader.backfillRequests == 1)
            #expect(reader.tokenAcknowledgements == 1)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollsByGroup[f.group] == [poll])
            let key = MovieNightPollBackfill.key(groupID: f.group, defaults: f.resources.defaults)
            #expect(stored.pollBackfillVersions[key] == MovieNightPollBackfill.version)
            let next = await f.nights.refreshFromCloudResult(context: context)
            #expect(next == .succeeded)
            #expect(reader.backfillRequests == 1)
            #expect(reader.deltaRequests == 2)
            #expect(reader.tokenAcknowledgements == 2)
            #expect(f.nights.pollsByGroup[f.group] == [poll])
        }
    }

    @Test(arguments: [false, true])
    func failedBackfillOrPartialDeltaDoesNotBecomeEmptyPollSuccess(deltaFailure: Bool) async throws {
        try await withPollReadFixture { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            if deltaFailure { reader.deltaRead = .failed(.unavailable) }
            else { reader.backfillFailure = MovieNightPollCloudProblem.unavailable }
            let result = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            if case .failed = result {} else { Issue.record("Eine fehlende Pollfähigkeit oder ein Teilread darf keinen Gesamterfolg liefern.") }
            #expect(reader.tokenAcknowledgements == 0)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollBackfillVersions.isEmpty)
            #expect(f.nights.eventsByGroup[f.group] == [f.event])
            #expect(f.nights.eventCloudReadByGroup[f.group] == .succeeded)
            let pollStatus = try #require(f.nights.pollCloudReadByGroup[f.group])
            if case .failed = pollStatus {} else {
                Issue.record("Der Pollread muss seinen eigenen Fehler behalten.")
            }
        }
    }

    @Test func durableSnapshotFailureDoesNotAcknowledgeTheTokenOrBackfill() async throws {
        try await withPollReadFixture { f, reader in
            reader.backfill.polls = [try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)]
            f.files.failWrite("movieNights.json")
            let result = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            if case .failed = result {} else { Issue.record("Ein Cloudread ohne bestätigten Persistenzwrite darf seinen Token nicht quittieren.") }
            #expect(reader.tokenAcknowledgements == 0)
            let failed = try await f.local.loadConfirmed()
            #expect(failed.pollBackfillVersions.isEmpty)
            let retry = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            #expect(retry == .succeeded)
            #expect(reader.backfillRequests == 2)
            #expect(reader.tokenAcknowledgements == 1)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.count == 1)
        }
    }

    @Test func lateBackfillAfterGroupRoundTripPublishesNeitherDataMarkerNorToken() async throws {
        try await withPollReadFixture { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            let gate = SnapshotBuildTestGate()
            reader.backfillGate = gate
            let context = f.movies.ratingWriteContext
            let refresh = Task { await f.nights.refreshFromCloudResult(context: context) }
            try await dataSafetyEventually("Der Upgradebackfill muss kontrolliert warten.") { gate.isHolding }
            f.activate("completion-other")
            f.activate(f.group)
            gate.release()
            let result = await refresh.value
            #expect(result == .superseded)
            #expect(reader.tokenAcknowledgements == 0)
            #expect(f.nights.pollsByGroup[f.group]?.isEmpty ?? true)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollBackfillVersions.isEmpty)
            #expect(stored.pollsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test(arguments: [false, true])
    func deltaCancellationOrDeleteWinsOverTheOlderFullBackfill(deleted: Bool) async throws {
        try await withPollReadFixture { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            var delta = MovieNightPollCloudBatch()
            if deleted { delta.deletedPollIDs = [poll.id] }
            else {
                let command = try MovieNightPollCommand.cancel(baseline: poll, now: PollTestSupport.now)
                guard case .update(_, let cancelled) = command.mutation else { throw MovieNightPollError.unreadable }
                delta.polls = [cancelled]
            }
            reader.deltaRead = .complete(delta)
            let result = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            #expect(result == .succeeded)
            let stored = try await f.local.loadConfirmed()
            if deleted {
                #expect(stored.pollsByGroup[f.group]?.isEmpty ?? true)
                #expect(stored.pollRemovedKeys.contains(MovieNightPollIdentity.pollRecordName(groupID: f.group, pollID: poll.id)))
            } else {
                let current = try #require(stored.pollsByGroup[f.group]?.first)
                #expect(try current.status() == .cancelled)
            }
            #expect(reader.tokenAcknowledgements == 1)
        }
    }

    @Test func completeLegacyFullSnapshotPersistsPollsWithoutAZoneToken() async throws {
        try await withPollReadFixture(zoned: false) { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            reader.fullRead = .complete(.init(polls: [poll], isFullSnapshot: true))
            let result = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            #expect(result == .succeeded)
            #expect(reader.fullRequests == 1)
            #expect(reader.deltaRequests == 0)
            #expect(reader.tokenAcknowledgements == 0)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollsByGroup[f.group] == [poll])
        }
    }

    @Test func accountInvalidationRequiresAFreshBackfillWithoutClearingOtherDomainData() async throws {
        try await withPollReadFixture { f, reader in
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            reader.backfill.polls = [poll]
            let first = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            #expect(first == .succeeded)
            #expect(reader.backfillRequests == 1)
            let firstKey = MovieNightPollBackfill.key(groupID: f.group, defaults: f.resources.defaults)
            f.nights.invalidateRefreshSession()
            let nextKey = MovieNightPollBackfill.key(groupID: f.group, defaults: f.resources.defaults)
            #expect(nextKey != firstKey)
            let second = await f.nights.refreshFromCloudResult(context: f.movies.ratingWriteContext)
            #expect(second == .succeeded)
            #expect(reader.backfillRequests == 2)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollBackfillVersions[firstKey] == MovieNightPollBackfill.version)
            #expect(stored.pollBackfillVersions[nextKey] == MovieNightPollBackfill.version)
            #expect(stored.eventsByGroup[f.group] == [f.event])
        }
    }
}
