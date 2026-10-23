import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class RatingContinuationTestFixture {
    let resources = DataSafetyResources(component: "rating-continuation")
    let checkpointFiles = PersistenceCheckpointTestFileAccess()
    let draftFiles = RatingDraftTestFileAccess()
    let clock = RatingCoordinatorTestClock()
    let transport = RatingCoordinatorTestTransport()
    let loader = MovieRatingIntegrationCloudLoader()
    let member = User(id: UUID(), name: "Marc")
    let namesake = User(id: UUID(), name: "Marc")
    let personalEpoch = UUID()
    let persistence: PersistenceManager
    let journal: RatingCoordinatorTestJournal
    let movies: MovieStore
    let users: UserStore
    let drafts: RatingDraftStore
    let handoff = AppRatingHandoffCoordinator()
    let navigation = AppShellState()
    let model = MovieRatingContinuationModel()
    private(set) var initialMovies: [Movie]
    var dismissals: [UUID] = []
    var nextRequests: [MovieRatingFlowRequest] = []

    init(useCloud: Bool = true) throws {
        let persistence = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults,
            debounceSeconds: 600, fileAccess: checkpointFiles)
        self.persistence = persistence
        journal = RatingCoordinatorTestJournal(rootURL: resources.rootURL)
        initialMovies = [
            Movie(title: "Zuletzt gesehen", year: "2026", watchedDate: Date(timeIntervalSince1970: 2_000)),
            Movie(title: "Früher gesehen", year: "2025", watchedDate: Date(timeIntervalSince1970: 1_000)),
            Movie(title: "Datum unbekannt", year: "2024")
        ]
        try persistence.saveMoviesImmediately(initialMovies, groupId: nil)
        try persistence.saveBacklogMoviesImmediately([], groupId: nil)
        persistence.saveUsers([member, namesake], groupId: nil)
        try persistence.saveMoviesImmediately(initialMovies, groupId: "other")
        try persistence.saveBacklogMoviesImmediately([], groupId: "other")
        persistence.saveUsers([member, namesake], groupId: "other")
        persistence.flushPendingWritesForTesting()
        let movies = MovieStore(useCloud: useCloud, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: resources.defaults,
            ratingJournal: journal,
            ratingTransport: transport, ratingTiming: clock, cloudLoader: loader,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false))
        self.movies = movies
        users = UserStore(useCloud: false, persistence: persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.selectedUser = member
        drafts = RatingDraftStore(rootURL: resources.rootURL.appendingPathComponent("drafts"),
            fileAccess: draftFiles, timing: clock, debounce: 600)
        navigation.activate(context: movies.ratingWriteContext)
        model.bind(movieStore: movies, userStore: users, handoff: handoff, navigation: navigation,
            contextProvider: { [weak movies, weak users, personalEpoch] in
                ClubHomeModel.liveContext(movieStore: movies, userStore: users, personalActivationID: personalEpoch)
            })
    }

    var context: ClubHomeContext {
        ClubHomeModel.liveContext(movieStore: movies, userStore: users, personalActivationID: personalEpoch)
    }

    func makeSession(_ request: MovieRatingFlowRequest? = nil) async -> MovieRatingFlowSession {
        let request = request ?? MovieRatingFlowRequest(movieId: initialMovies[0].id,
            writeContext: movies.ratingWriteContext, entry: .ownRating)
        let admission: (@MainActor () -> Bool)? = continuationAdmission(for: request)
        let session: MovieRatingFlowSession = MovieRatingFlowSession(
            request: request, draftStore: drafts, continuationAdmission: admission
        )
        await session.activate(movieStore: movies, userStore: users)
        model.hostDidAppear(request)
        return session
    }

    private func continuationAdmission(for request: MovieRatingFlowRequest) -> (@MainActor () -> Bool)? {
        guard request.continuationID != nil else { return nil }
        let continuationModel = model
        return { continuationModel.admits(request) }
    }

    func register(_ session: MovieRatingFlowSession, beforeCheckpoint: (@MainActor () async -> Void)? = nil) {
        let requestID = session.request.id
        let closeAction: @MainActor () async -> Bool = {
            if let beforeCheckpoint { await beforeCheckpoint() }
            let secured: Bool = await session.checkpointForNavigation()
            return secured
        }
        let dismissAction: @MainActor () -> Void = { [weak self] in
            guard let self else { return }
            self.dismissals.append(requestID)
        }
        let registered: Bool = handoff.register(id: requestID, close: closeAction, dismiss: dismissAction)
        #expect(registered)
    }

    func advance(_ session: MovieRatingFlowSession) async {
        await model.saveAndContinue(session: session, openNext: { [weak self] id in
            guard let self, let next = self.model.takeNextRequest(runID: id) else { return }
            self.nextRequests.append(next)
        })
    }

    func didDismiss(_ session: MovieRatingFlowSession) {
        session.didDisappear()
        model.hostDidDisappear(session.request)
        handoff.didDismiss(id: session.request.id)
    }

    func stage(_ movieID: UUID, comment: String) async throws {
        let key = RatingDraftKey(groupId: movies.currentGroupId, movieId: movieID, reviewerId: member.id)
        _ = try await drafts.load(key: key)
        try drafts.stage(RatingDraft(key: key, content: .init(comment: comment), updatedAt: clock.now, baseline: nil))
        try await drafts.flush()
    }

    func dispose() {
        draftFiles.operationGate.release()
        model.stop()
        handoff.cancelPending()
        movies.ratingSyncCoordinator?.cancelScheduledFlush()
        transport.releaseAll()
        loader.cancelPendingRead()
        checkpointFiles.failWrites = false
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
        try? resources.dispose()
    }
}
