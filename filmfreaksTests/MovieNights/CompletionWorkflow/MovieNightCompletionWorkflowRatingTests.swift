import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowRatingTests {
    @Test func transferAndAnOlderRatingAckCannotLoseANewerTextContribution() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let cloud = RatingCoordinatorTestTransport()
        defer { cloud.releaseAll() }
        f.movies.configureRatingSync(transport: cloud)
        f.movies.restoreAllPendingRatings()
        let ratings = try #require(f.movies.ratingSyncCoordinator)
        var firstRating = f.backlog.ratings[0]
        firstRating.comment = "Erste ausstehende Fassung"
        let old = try ratings.queueUpsert(rating: firstRating, movieId: f.backlog.id, groupId: f.group)
        f.movies.restorePendingRatings(groupId: f.group)
        cloud.hold = true
        f.movieTransport.online = true
        let upload = Task { await ratings.flushNow() }
        try await dataSafetyEventually("Die erste Ratingzustellung muss im lokalen Transport warten.") { cloud.sent.count == 1 }
        let request = try f.request()
        let completed = await f.coordinator.complete(request)
        #expect(completed.status == .syncPending)
        var newer = firstRating
        newer.comment = "Neuere reine Textbewertung nach dem Filmabend"
        let saved = await f.movies.upsertRating(for: f.backlog.id, rating: newer, context: f.movies.ratingWriteContext)
        #expect(saved == .savedPendingSync)
        let current = try #require(ratings.pendingEntries(groupId: f.group).first).mutation
        #expect(current.id != old.id)
        cloud.finish(old, with: .success(.applied(serverRating: old.rating)))
        try await dataSafetyEventually("Die neue Ratinggeneration muss nach dem alten ACK gesendet werden.") { cloud.sent.count == 2 }
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings.first?.comment == newer.comment)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).first?.mutation.id == current.id)
        #expect(cloud.sent.allSatisfy { $0.operation == .upsert && $0.key.movieId == f.backlog.id })
        cloud.finish(current, with: .success(.applied(serverRating: current.rating)))
        await upload.value
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.restart()
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings.first?.comment == newer.comment)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.watchedDate == request.intent.completion.watchedDate)
        await f.cleanup()
    }

    @Test func anOlderCloudReadCannotReturnAnAcknowledgedTransferToBacklog() async throws {
        let loader = MovieRatingIntegrationCloudLoader()
        let f = try CompletionWorkflowFixture(cloudQueues: true, cloudLoader: loader)
        try await f.seed()
        loader.movieSnapshot = .init(entries: [CloudMovieEntry(movie: f.watched, isBacklog: false),
            CloudMovieEntry(movie: f.backlog, isBacklog: true)], deletedMovieIDs: [], isFullSnapshot: true)
        loader.ratingSnapshot = .init(ratingsByMovieId: [f.watched.id: f.watched.ratings, f.backlog.id: f.backlog.ratings],
            deletedKeys: [], isFullSnapshot: true)
        loader.holdMovies = true
        let read = Task { await f.movies.loadFromCloud() }
        try await dataSafetyEventually("Der alte Cloudbestand muss vor der Übernahme angefordert sein.") { loader.requestedGroups.count == 1 }
        let request = try f.request()
        let completed = await f.coordinator.complete(request)
        #expect(completed.isLocallyComplete)
        f.movieTransport.online = true
        await f.movies.cloudSyncCoordinator?.flushNow()
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        loader.finishMovies(loader.movieSnapshot)
        let readResult = await read.value
        #expect(readResult == .succeeded)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.watchedDate == request.intent.completion.watchedDate)
        await f.cleanup()
    }

    @Test func theActualDraftFlowMustRetryAFailedCheckpointBeforeCompletionCanProceed() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let drafts = RatingDraftStore(rootURL: f.resources.rootURL, fileAccess: f.files, debounce: 600)
        let flow = MovieRatingFlowSession(request: .init(movieId: f.watched.id,
            writeContext: f.movies.ratingWriteContext, entry: .ownRating), draftStore: drafts)
        await flow.activate(movieStore: f.movies, userStore: f.users)
        let editor = flow.editor
        let key = try #require(editor.context?.key)
        let raw = "  Noch nicht abgegeben\n\nDieser Absatz bleibt roh erhalten.  "
        editor.editComment(raw)
        let draftURL = GroupScopedStorage.ratingDraftURL(root: f.resources.rootURL, key: key)
        f.files.failWrite(draftURL.lastPathComponent)
        let host = AppRatingHandoffCoordinator()
        let dismissal = TestEventCounter()
        host.register(id: flow.request.id, close: { await flow.checkpointForNavigation() }, dismiss: { dismissal.increment() })
        f.handoffs.register(windowID: UUID(), coordinator: host)
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der echte Entwurfscheckpoint muss fehlschlagen und den Host erhalten.") { host.checkpointFailed }
        #expect(flow.editor === editor && editor.content.comment == raw)
        #expect(editor.errorMessage != nil)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.movies == [f.watched])
        #expect(dismissal.value == 0)
        host.retry()
        try await dismissal.wait()
        #expect(try f.journal.entries().isEmpty)
        host.didDismiss(id: flow.request.id)
        let result = await action.value
        #expect(result.isLocallyComplete)
        let restored = try await RatingDraftStore(rootURL: f.resources.rootURL).load(key: key)
        #expect(restored?.content.comment == raw)
        #expect(f.movies.movies.first(where: { $0.id == f.watched.id })?.ratings == f.watched.ratings)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }
}
