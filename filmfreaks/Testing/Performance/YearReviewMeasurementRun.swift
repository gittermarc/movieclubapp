#if DEBUG && targetEnvironment(simulator)
import Foundation

/// A measured process loads the v1 publication once and initially owns only
/// the route. No tab, dashboard, background refresh or discovery consumer.
@MainActor
final class YearReviewMeasurementRun {
    nonisolated enum Failure: String, Error {
        case configuration, isolation, warm, selection, counts, publication, render, correction, receipt
    }

    private struct LocalClock: RatingSyncTiming {
        let now: Date
        func sleep(for seconds: TimeInterval) async throws { throw CancellationError() }
    }

    typealias Meter = YearReviewMeasurementMeter
    let request: YearReviewMeasurementRequest
    let resources: DataSafetyResources
    let movies: MovieStore
    let users: UserStore
    let settings: DisplaySettings
    let meter: Meter
    let clock: YearInReviewClock
    let opening: YearInReviewOpening
    let calendar: Calendar
    let now: Date
    let originalRevision: UInt64
    var metrics: [String: Double] = [:]
    var small: Bool { request.count == 100 }

    init(_ request: YearReviewMeasurementRequest) throws {
        try request.claim()
        let resources = DataSafetyResources(appShellSessionID: request.session)
        let group = AppShellUITestFixture.groupA
        try PerformanceCollection.validate(count: request.count, groupID: group, resources: resources)
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        guard let zone = TimeZone(secondsFromGMT: 0) else { throw Failure.configuration }
        calendar.timeZone = zone
        guard let now = calendar.date(from: DateComponents(year: 2030, month: 10, day: 18, hour: 12)),
              PerformanceCollection.latestViewing.addingTimeInterval(3_600) == now else {
            throw Failure.configuration
        }
        let moment = YearInReviewMoment(now: now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        let meter = Meter()
        let sources = YearReviewMeasurementSources(meter: meter)
        let selection = AppLaunchSelection(persistence: resources.persistence, defaults: resources.defaults)
        let dependencies = MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            ratingTiming: LocalClock(now: now), cloudLoader: sources, recoveryLoader: sources,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, quickAddNow: { now },
            optionalMetadataService: sources.metadata(now: now), automaticallyEnrichMovieMetadata: false
        )
        let movies = MovieStore(useCloud: false, dependencies: dependencies, launchSelection: selection)
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              automaticallyLoadInitialCloudData: false, memberReader: sources, launchSelection: selection)
        sources.observeRefresh(movies: movies, users: users)
        users.activate(context: movies.ratingWriteContext)
        try PerformanceCollection.validateLoaded(count: request.count, groupID: group, movies: movies.movies,
                                                 backlog: movies.backlogMovies, users: users.users)
        self.request = request
        self.resources = resources
        self.movies = movies
        self.users = users
        self.calendar = calendar
        self.now = now
        self.clock = YearInReviewClock { moment }
        self.meter = meter
        self.originalRevision = movies.libraryRevision
        self.settings = DisplaySettings(defaults: resources.defaults)
        self.opening = YearInReviewOpening(id: UUID(), context: movies.ratingWriteContext)
        try requireCold()
    }

    func requireCold() throws {
        try requireIsolated()
        guard users.selectedUser?.id == PerformanceCollection.members[0].id,
              opening.model == nil, meter.reading == Meter.Reading(),
              movies.libraryRevision == originalRevision else { throw Failure.warm }
    }

    func requireIsolated() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        guard runtime.requiresIsolation, !runtime.allowsLiveServices, runtime.uiFixture?.kind == .appShell,
              runtime.uiFixture?.sessionID == request.session, runtime.defaultsSuiteName == request.suite,
              movies.ratingWriteContext == opening.context, users.activeRefreshContext == opening.context,
              movies.cloudStore == nil, movies.cloudRatingStore == nil, !users.useCloud,
              !movies.automaticallyStartCloudSync, !movies.automaticallyEnrichMovieMetadata,
              meter.reading.sourceCalls == 0 else { throw Failure.isolation }
    }
}
#endif
