import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRouletteFilterPoolTests {
    @Test func changingTheEffectivePoolCancelsAnOldSpinWithoutFallback() async {
        let gate = RouletteFilterSpinGate()
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: { await gate.wait() })
        let movie = makeMovie(title: "Action", genres: [28])
        let context = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()))
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club",
            presets: [], filterContext: context)
        let revision = model.poolRevision
        model.spin()
        await gate.waitUntilStarted()
        #expect(model.isSpinning)

        session.state.maximumRuntimeMinutes = 120
        #expect(model.candidates.isEmpty)
        #expect(model.poolRevision != revision)
        #expect(!model.isSpinning)
        #expect(model.winningCandidate == nil)
        #expect(!model.canSuggestMovieNight)
        #expect(model.emptyStateTitle == "Noch nicht genug Daten")
        model.spin()
        #expect(!model.isSpinning)
        await gate.release()
        await Task.yield()
        #expect(model.winningCandidate == nil)
        #expect(model.candidates.isEmpty)
    }

    @Test func explicitUnknownInclusionAndResetPreserveSessionExclusionsAndSourceData() {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session)
        let first = makeMovie(title: "Action", genres: [28])
        let second = makeMovie(title: "Drama", genres: [18])
        let original = [first, second]
        model.update(backlogMovies: original, currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        #expect(model.removeCandidateFromCurrentSession(candidateId: first.id))
        session.state.genreIDs = [28]
        #expect(model.candidates.isEmpty)
        #expect(model.emptyStateTitle == "Alle Treffer für diese Runde entfernt")
        session.state.genreIDs = []
        session.state.maximumRuntimeMinutes = 120
        #expect(model.candidates.isEmpty)
        session.state.includeUnknown = true
        #expect(model.candidates.map(\.id) == [second.id])
        session.state = MovieSelectionFilterState()
        #expect(model.candidates.map(\.id) == [second.id])
        #expect(model.excludedCandidateCount == 1)
        model.restoreExcludedCandidates()
        #expect(Set(model.candidates.map(\.id)) == Set(original.map(\.id)))
        #expect(first.genreIds == [28])
        #expect(second.genreIds == [18])
        #expect(first.watchedDate == nil && second.watchedDate == nil)
    }

    @Test func anAlreadyFinishedWinnerLosesProposalRightsWhenTheFilteredPoolChanges() async {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: {})
        let movie = makeMovie(title: "Action", genres: [28])
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        model.spin()
        await model.waitForSpinCompletion()
        #expect(model.winningCandidate?.id == movie.id)
        #expect(model.canSuggestMovieNight)
        let revision = model.poolRevision

        session.state.genreIDs = [18]
        #expect(model.candidates.isEmpty)
        #expect(model.winningCandidate == nil)
        #expect(!model.canSuggestMovieNight)
        #expect(model.poolRevision != revision)
        #expect(model.emptyStateTitle == "Keine passenden Filme")
    }

    @Test func changingFilterCriteriaInvalidatesTheWinnerEvenWhenEveryCandidateStillMatches() async {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: {})
        let movie = makeMovie(title: "Action und Drama", genres: [28, 18])
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        session.state.genreIDs = [28]
        model.spin()
        await model.waitForSpinCompletion()
        let revision = model.poolRevision
        #expect(model.winningCandidate?.id == movie.id)
        #expect(model.validateWinnerForAdoption(candidateID: movie.id, expectedPoolRevision: revision))

        session.state.genreIDs = [18]
        #expect(model.candidates.map(\.id) == [movie.id])
        #expect(model.poolRevision != revision)
        #expect(model.winningCandidate == nil)
        #expect(!model.validateWinnerForAdoption(candidateID: movie.id, expectedPoolRevision: revision))
        #expect(model.decisionReviewMessage != nil)

        session.state.genreIDs = [28]
        #expect(!model.validateWinnerForAdoption(candidateID: movie.id, expectedPoolRevision: revision))
        #expect(!model.isSpinning)
        model.spin()
        await model.waitForSpinCompletion()
        #expect(model.winningCandidate?.id == movie.id)
        #expect(model.decisionReviewMessage == nil)
    }

    @Test func changedDecisionDuringSpinCannotPublishTheFrozenOldWinnerWithTheSamePool() async {
        let gate = RouletteFilterSpinGate()
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: { await gate.wait() })
        let movie = makeMovie(title: "Action und Drama", genres: [28, 18])
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        session.state.genreIDs = [28]
        model.spin()
        await gate.waitUntilStarted()
        let revision = model.poolRevision
        session.state.genreIDs = [18]
        #expect(model.candidates.map(\.id) == [movie.id])
        #expect(!model.isSpinning)
        #expect(model.poolRevision != revision)
        await gate.release()
        await Task.yield()
        #expect(model.winningCandidate == nil)
        #expect(!model.canSuggestMovieNight)
    }

    @Test func replacementMetadataForTheSameMovieUUIDCannotKeepTheOldFrozenMovieReference() async {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: {})
        var movie = makeMovie(title: "Original", genres: [28])
        movie.tmdbId = 42
        let context = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()))
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: context)
        model.spin()
        await model.waitForSpinCompletion()
        let revision = model.poolRevision
        #expect(model.winningCandidate?.movieRef.tmdbId == 42)

        movie.tmdbId = 43
        movie.title = "Korrigierter Film"
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: context)
        #expect(model.candidates.map(\.id) == [movie.id])
        #expect(model.winningCandidate == nil)
        #expect(!model.validateWinnerForAdoption(candidateID: movie.id, expectedPoolRevision: revision))
        #expect(model.candidates.first?.movieRef.tmdbId == 43)
    }

    @Test func preservedPresetReferencesWithoutLocalMoviesRemainExplicitlyUnknown() {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session)
        let ref = MovieNightMovieRef(movie: makeMovie(title: "Nicht lokal", genres: []))
        let preset = MovieRoulettePreset(groupId: "club", name: "Gespeichert", sortIndex: 0, movieRefs: [ref])
        model.update(backlogMovies: [], currentGroupId: "club", currentGroupName: "Club", presets: [preset],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        model.selectSource(.preset)
        #expect(model.candidates.map(\.id) == [ref.movieId])
        session.state.genreIDs = [28]
        #expect(model.candidates.isEmpty)
        #expect(session.unknownIDs == [ref.movieId])
        session.state.includeUnknown = true
        #expect(model.candidates.map(\.id) == [ref.movieId])
        #expect(model.selectedPreset == preset)
    }

    @Test func factsUseTheDisplayedGroupScopedMovieWhenAnotherGroupReusesItsUUID() {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session)
        let active = makeMovie(title: "Aktiver Actionfilm", genres: [28])
        var foreign = active
        foreign.groupId = "anderer-club"
        foreign.genreIds = [18]
        model.update(backlogMovies: [foreign, active], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        session.state.genreIDs = [28]
        #expect(model.candidates.map(\.id) == [active.id])
        #expect(session.factsByID[active.id]?.genreIDs == [28])
        session.state.genreIDs = [18]
        #expect(model.candidates.isEmpty)
    }

    @Test func profileRoundTripInvalidatesImmediatelyBeforeSwiftUICanCoalesceIt() {
        let resources = DataSafetyResources(component: "roulette-filter-activation")
        defer {
            resources.persistence.cancelPendingWritesForTesting()
            try? resources.dispose()
        }
        let movies = MovieStore(useCloud: false, dependencies: .init(persistence: resources.persistence,
            defaults: resources.defaults, automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false))
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false)
        let first = User(name: "Erstes Mitglied")
        let second = User(name: "Zweites Mitglied")
        users.users = [first, second]
        users.selectedUser = first
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session)
        model.bindActivationSources(movies: movies, users: users)
        let movie = makeMovie(title: "Action", genres: [28])
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID()), memberID: first.id))
        session.state.genreIDs = [28]
        model.spin()
        let activation = model.activationRevision

        users.selectedUser = second
        let middle = model.activationRevision
        users.selectedUser = first
        #expect(middle != activation)
        #expect(model.activationRevision != middle)
        #expect(model.activationRevision != activation)
        #expect(!model.isSpinning)
        #expect(model.winningCandidate == nil)
        #expect(session.state == MovieSelectionFilterState())
    }

    @Test func updatingTheSamePoolUnderANewFullActivationInvalidatesWithoutStoreBindings() {
        let session = makeSession()
        let model = MovieRouletteViewModel(selectionFilter: session)
        let movie = makeMovie(title: "Action", genres: [28])
        let first = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()), memberID: UUID())
        let second = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()), memberID: first.memberID)
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [], filterContext: first)
        let activation = model.activationRevision
        model.spin()
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [], filterContext: second)
        #expect(model.activationRevision != activation)
        #expect(!model.isSpinning)
        #expect(model.winningCandidate == nil)
        let middle = model.activationRevision
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [], filterContext: first)
        #expect(model.activationRevision != middle)
        #expect(model.activationRevision != activation)
        #expect(model.candidates.map(\.id) == [movie.id])
    }

    private func makeSession() -> MovieSelectionFilterSession {
        MovieSelectionFilterSession(reader: MovieSelectionCacheReader { _ in .init(status: .missing) })
    }

    private func makeMovie(title: String, genres: [Int]) -> Movie {
        var movie = Movie(title: title, year: "2026")
        movie.groupId = "club"
        movie.genreIds = genres
        return movie
    }
}

private actor RouletteFilterSpinGate {
    private var started = false
    private var startWaiter: CheckedContinuation<Void, Never>?
    private var waiter: CheckedContinuation<Void, Never>?

    func wait() async {
        started = true
        startWaiter?.resume()
        startWaiter = nil
        await withCheckedContinuation { waiter = $0 }
    }

    func waitUntilStarted() async {
        if started { return }
        await withCheckedContinuation { startWaiter = $0 }
    }

    func release() {
        waiter?.resume()
        waiter = nil
    }
}
