import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCloudStoreBoundaryTests {
    @Test func pendingReapplicationAcknowledgementRecoversAfterAnotherDeviceResolvedIt() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let transport = try FilmFinalizationStoreTestTransport(poll: poll, event: f.event,
                movies: f.movies.backlogMovies)
            let writer = MovieNightPollFinalizationCloudWriter(access: transport.access,
                now: { PollTestSupport.now })
            _ = try await writer.claim(plan, zoneID: nil, parent: nil, isCurrent: { true })
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let moved = try MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3600),
                requestedAt: PollTestSupport.now).apply(to: f.event, actorID: f.member.id)
            var local = try await f.local.loadConfirmed()
            local.eventsByGroup[f.group] = [moved]
            try await f.local.writeVerified(local)
            try transport.access.install(moved)
            let application = MovieNightFilmPollApplication(eventBaseline: moved,
                authorizedAt: PollTestSupport.now, actorID: f.member.id)
            _ = try await f.local.stageFilmApplication(plan, application: application,
                permit: MovieNightCompletionPermit())
            _ = try await writer.authorizeFilmApplication(plan, application: application,
                zoneID: nil, parent: nil, isCurrent: { true })
            _ = try await writer.deliver(plan, zoneID: nil, parent: nil, isCurrent: { true })
            let store = try await makeStore(f, transport: transport)
            let result = await store.finalizePoll(plan,
                authority: f.planningAuthority(nights: store), now: PollTestSupport.now)
            #expect(result == .acceptedPendingSync(plan.operationID))
            let acknowledged = try await f.local.loadConfirmed()
            #expect(acknowledged.pollFinalizations.first?.pendingFilmApplication == nil)
            #expect(acknowledged.pollFinalizations.first?.plan == plan)
            let queue = try #require(store.cloudSyncCoordinator)
            queue.cancelScheduledFlush()
            transport.online = true
            await queue.flushNow()
            let confirmed = try await f.local.loadConfirmed()
            #expect(confirmed.pollFinalizations.first?.phase == .resolved)
            #expect(confirmed.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(confirmed.eventsByGroup[f.group]?.first?.proposedStart == moved.proposedStart)
            #expect(confirmed.eventsByGroup[f.group]?.count == 1)
            #expect(transport.ordinaryEventWriteCount == 0)
            queue.cancelScheduledFlush()
            await store.flushPendingPersistence()
        }
    }

    @Test func actualCloudCasAndReadBackPrecedeTheLocalAssignedFilmAndFinalReceipt() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let transport = try FilmFinalizationStoreTestTransport(poll: poll, event: f.event,
                movies: f.movies.backlogMovies)
            let store = try await makeStore(f, transport: transport)
            let queue = try #require(store.cloudSyncCoordinator)
            let result = await store.finalizePoll(plan,
                authority: f.planningAuthority(nights: store), now: PollTestSupport.now)
            #expect(result == .acceptedPendingSync(plan.operationID))
            let staged = try await f.local.loadConfirmed()
            #expect(staged.eventsByGroup[f.group] == [f.event])
            #expect(staged.pollFinalizations.first?.phase == .claimed)
            #expect(staged.pollFinalizations.first?.cloudPending == true)
            #expect(store.events(for: f.group) == [f.event])
            queue.cancelScheduledFlush()
            transport.online = true
            await queue.flushNow()
            let committed = try await f.local.loadConfirmed()
            #expect(committed.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(committed.pollFinalizations.first?.phase == .resolved)
            #expect(committed.pollFinalizations.first?.cloudPending == false)
            queue.cancelScheduledFlush()
            await queue.flushNow()
            let journal = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(journal.isEmpty)
            #expect(transport.ordinaryEventWriteCount == 0)
            #expect(transport.deliveredActivities.filter { $0.id == plan.operationID }.count == 1)
            queue.cancelScheduledFlush()
            await store.flushPendingPersistence()
        }
    }

    @Test func cloudTargetConflictLeavesTheOriginalFilmAndDurableBoundResultUnassigned() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let transport = try FilmFinalizationStoreTestTransport(poll: poll, event: f.event,
                movies: f.movies.backlogMovies)
            let store = try await makeStore(f, transport: transport)
            let queue = try #require(store.cloudSyncCoordinator)
            let result = await store.finalizePoll(plan,
                authority: f.planningAuthority(nights: store), now: PollTestSupport.now)
            #expect(result == .acceptedPendingSync(plan.operationID))
            let move = MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3600),
                requestedAt: PollTestSupport.now)
            let cloudChanged = try move.apply(to: f.event, actorID: f.member.id)
            try transport.access.install(cloudChanged)
            queue.cancelScheduledFlush()
            transport.online = true
            await queue.flushNow()
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(saved.pollFinalizations.first?.phase == .claimed)
            #expect(saved.pollFinalizations.first?.plan == plan)
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.contains { $0.finalizationPlan == plan })
            #expect(transport.ordinaryEventWriteCount == 0)
            #expect(transport.deliveredActivities.isEmpty)
            queue.cancelScheduledFlush()
            await store.flushPendingPersistence()
        }
    }

    private func makeStore(_ f: CompletionWorkflowFixture,
        transport: FilmFinalizationStoreTestTransport
    ) async throws -> MovieNightStore {
        let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
            contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
            dirtyJournal: f.nightJournal, networkIsAvailable: { transport.online }, finalizationCloud: transport)
        await store.initialLoadTask?.value
        store.activate(context: f.movies.ratingWriteContext)
        let queue = try #require(store.cloudSyncCoordinator)
        queue.finalizationAdmission = { _ in
            let authority = f.planningAuthority(nights: store)
            try await authority.verifyAccess()
            return authority
        }
        queue.finalizationDidSync = { plan, poll, authority in
            try await store.acknowledgePollFinalization(plan, poll: poll, authority: authority)
        }
        return store
    }
}
