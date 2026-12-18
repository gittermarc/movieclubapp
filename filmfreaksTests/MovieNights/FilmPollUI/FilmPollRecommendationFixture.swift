import Foundation
import Testing
@testable import filmfreaks

/// One accepted UUID, one namesake without an answer. Three local
/// candidates and two rated movies belong to the same group.
@MainActor
struct FilmPollRecommendationFixture {
    typealias Club = MovieTasteClubFixture

    let model: MovieNightFilmPollCreateModel
    let filters: MovieSelectionFilterSession
    let drama: Movie
    let action: Movie
    let comedy: Movie
    let ticks: TestEventCounter
    let cacheReads: TestEventCounter

    init(_ f: CompletionWorkflowFixture, hasTarget: Bool = true) async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        try #require(f.nights.isLoaded && f.users.activeRefreshContext == f.movies.ratingWriteContext)
        let answer = try f.answerChange(.accepted)
        let recorded = await f.nights.answer(answer, authority: f.planningAuthority())
        try #require(recorded == .confirmed(answer.operationID))

        var low = Club.film(11, [Club.row(51, f.member, 1)], genre: 18)
        var high = Club.film(12, [Club.row(52, f.member, 9)], genre: 28)
        low.groupId = f.group
        high.groupId = f.group
        f.movies.movies = [low, high]
        func candidate(_ id: UInt8, _ title: String, _ genre: Int) -> Movie {
            var movie = Movie(id: Club.id(id), title: title, year: "2025",
                              tmdbId: Int(id), genreIds: [genre], addedAt: Club.date)
            movie.groupId = f.group
            return movie
        }
        drama = candidate(21, "Abend", 18)
        action = candidate(22, "Berlin", 28)
        comedy = candidate(23, "Celsius", 35)
        f.movies.backlogMovies = [drama, action, comedy]
        f.persistence.flushPendingWritesForTesting()
        await f.nights.flushPendingPersistence()

        let clock = TestEventCounter()
        let reads = TestEventCounter()
        ticks = clock
        cacheReads = reads
        let now: @Sendable () -> Date = {
            PollTestSupport.now.addingTimeInterval(Double(clock.value) * 11)
        }
        let country = TMDbWatchProvidersCountry(link: nil, flatrate: [
            .init(provider_id: 8, provider_name: "Test", logo_path: nil, display_priority: nil)
        ], ads: nil, free: nil, rent: nil, buy: nil)
        let cached = MoviePlanningProvidersResult.confirmed(country, status: .fresh,
            cachedAt: PollTestSupport.now, expiresAt: PollTestSupport.now.addingTimeInterval(10))
        filters = MovieSelectionFilterSession(reader: .init { _ in .init(status: .missing) },
            enrichment: MovieSelectionEnrichmentModel(now: now),
            providerReader: .init { _, _ in
                reads.increment()
                return cached
            }, now: now)
        let identity = MovieNightPresentationIdentity(movies: f.movies, users: f.users, nights: f.nights)
        model = MovieNightFilmPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
            movies: f.movies, users: f.users, eventID: hasTarget ? f.event.id : nil,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now },
            presentationIdentity: identity)
        filters.bindActivationSources(movies: f.movies, users: f.users, metadata: nil)
        updateSource()
    }

    func snapshot(_ search: String = "") -> MovieNightPollPickerSnapshot {
        MovieNightPollPickerSnapshot(model: model, filters: filters, search: search)
    }

    func updateSource() {
        filters.update(movies: snapshot().sourceMovies,
            context: .init(context: model.movies.ratingWriteContext,
                           memberID: model.users.selectedUser?.id,
                           profileActivationID: model.users.groupActivationID))
    }

    func preset(_ id: UInt8, _ films: [Movie]) -> MovieRoulettePreset {
        MovieRoulettePreset(id: Club.id(id), groupId: model.groupID, name: "Quelle \(id)",
            sortIndex: Int(id), movieRefs: films.map { MovieNightMovieRef(movie: $0) },
            updatedAt: PollTestSupport.now)
    }
}
