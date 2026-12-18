#if DEBUG && targetEnvironment(simulator)
import Foundation

/// A measured process mounts no tab and owns exactly one search consumer.
/// Construction and the personal feedback read precede the explicit open.
@MainActor
final class DiscoveryMeasurementRun {
    nonisolated enum Failure: Error {
        case owner, preloaded, publication, counts, timing, mutation, replacement, action
    }

    private struct Clock: RatingSyncTiming {
        let now: Date
        func sleep(for seconds: TimeInterval) async throws { throw CancellationError() }
    }

    let request: DiscoveryMeasurementRequest
    let pages: DiscoveryMeasurementPages
    let resources: DataSafetyResources
    let movies: MovieStore
    let users: UserStore
    let collection: MovieSearchCollection
    let feedback: MovieFeedbackStore
    let model: MovieSearchViewModel
    let settings: DisplaySettings
    let meter: DiscoveryMeasurementMeter

    init(request: DiscoveryMeasurementRequest) throws {
        self.request = request
        let pages = try request.claim()
        let resources = DataSafetyResources(appShellSessionID: request.session)
        let count = request.count
        let group = AppShellUITestFixture.groupA
        try PerformanceCollection.validate(count: count, groupID: group, resources: resources)
        let persistence = resources.persistence
        let defaults = resources.defaults
        let selection = AppLaunchSelection(persistence: persistence, defaults: defaults)
        let clock = PerformanceCollection.latestViewing.addingTimeInterval(3_600)
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: defaults, ratingTiming: Clock(now: clock),
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, quickAddNow: { clock },
            automaticallyEnrichMovieMetadata: false), launchSelection: selection)
        let users = UserStore(useCloud: false, persistence: persistence, defaults: defaults,
                              launchSelection: selection)
        users.activate(context: movies.ratingWriteContext)
        try PerformanceCollection.validateLoaded(count: count, groupID: group, movies: movies.movies,
                                                 backlog: movies.backlogMovies, users: users.users)
        guard users.selectedUser?.id == PerformanceCollection.members[0].id else { throw Failure.owner }
        self.pages = pages
        self.resources = resources
        self.movies = movies
        self.users = users
        settings = DisplaySettings(defaults: defaults)
        collection = MovieSearchCollection(store: movies, userStore: users)
        feedback = MovieFeedbackStore(movies: movies, users: users, disk: MovieFeedbackDisk(root: request.root))
        let meter = DiscoveryMeasurementMeter()
        self.meter = meter
        let client = pages.client(directory: request.cache, clock: clock, meter: meter)
        model = MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in throw TMDbError.requestFailed },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: client, now: { clock },
            rankClub: { value, request, input, hidden in
                meter.count("rankRuns")
                return DiscoveryMeasurementMeter.$active.withValue(meter) {
                    value.ranked(for: request, input: input, hiddenIDs: hidden)
                }
            }))
    }

    func ready() async throws {
        guard let context = feedback.context else { throw Failure.owner }
        await feedback.load(context: context)
        guard feedback.context == context, feedback.state.snapshot != nil,
              feedback.state.error == nil, feedback.entries.isEmpty else { throw Failure.owner }
        model.bindDiscovery(to: collection, defaults: resources.defaults, feedback: feedback)
        model.discoveryBinding?.measurement = meter
        guard model.discoveryFeedback.canHide, model.discoveryRead == nil,
              model.club.displayed == nil, !model.discoveryIsVisible else { throw Failure.preloaded }
    }

    var ids: [Int] { model.discoveryRows.first?.shelf.results.map(\.id) ?? [] }

    func validatePublication() throws {
        guard model.currentDiscoveryInput?.seedIDs == pages.seeds,
              let row = model.discoveryRows.first, row.phase == .ready,
              row.value?.unfilteredResponse?.results.count == 56,
              row.value?.unfilteredResponse?.origins?.count == 60,
              row.value?.rankedRecommendations?.first?.score != nil,
              row.value?.rankedRecommendations?.map(\.result.id) == ids,
              model.club.displayed != nil, model.clubCards?.publication != nil,
              ids.count == 12, Set(ids).count == 12, ids.allSatisfy({ $0 >= 8_600_000 })
        else { throw Failure.publication }
    }
}
#endif
