import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollBallotPendingTests {
    @Test func durableOfflineAnswerRemainsSavedThroughSyncFailureAndRestart() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let transport = PollQueueTestTransport()
            let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false })
            await store.initialLoadTask?.value
            store.activate(context: f.movies.ratingWriteContext)
            let model = FilmPollUISupport.ballot(poll, f, nights: store)
            model.chooseNoFavorites()
            let result = await model.save()
            let ballot = try #require(model.ballotBaseline)
            #expect(result == .acceptedPendingSync(ballot.revision))
            #expect(!model.hasChanges && !model.needsStorageRetry)
            store.lastCloudSyncErrorByGroup[f.group] = "Isolierter Synchronisierungsfehler"
            #expect(store.pollSyncMessage(groupID: f.group, pollID: poll.id,
                memberID: f.member.id)?.contains("Synchronisierung fehlgeschlagen") == true)
            #expect(model.intendedState == .submitted && model.favoriteOptionIDs.isEmpty)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.first == ballot)
            #expect(snapshot.pollRecords.first(where: { $0.id == ballot.revision })?.cloudPending == true)
            #expect(transport.attempts == 0)
            store.cloudSyncCoordinator?.cancelScheduledFlush()
            await store.flushPendingPersistence()
            await f.restart()
            let reopened = FilmPollUISupport.ballot(poll, f)
            #expect(reopened.ballotBaseline == ballot)
            #expect(reopened.intendedState == .submitted && !reopened.canSave)
        }
    }
}
