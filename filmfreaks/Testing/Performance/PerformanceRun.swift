#if DEBUG
import Combine
import Dispatch
import Foundation

/// One measured launch. No generator, collection seed or cache prefill belongs here.
@MainActor
final class PerformanceRun: ObservableObject {
    let resources: DataSafetyResources
    let caches: PerformanceCaches
    let cast: PerformanceCastTail
    private weak var movieStore: MovieStore?
    private weak var userStore: UserStore?
    let readings = PerformanceReadings()
    let request: PerformanceRequest
    private var statistics: PerformanceStatistics?
    private var context: MovieRatingWriteContext?
    private(set) var problem = ""
    private(set) var json = ""
    @Published private(set) var state = "loading"
    @Published private(set) var pending = false

    init(request: PerformanceRequest) throws {
        self.request = request
        let start = DispatchTime.now()
        let resources = DataSafetyResources(appShellSessionID: request.sessionID)
        self.resources = resources
        readings.persistenceFinished(since: start)
        try PerformanceCollection.validate(count: request.count, groupID: AppShellUITestFixture.groupA,
                                           resources: resources)
        // Avoid migrating an absent selection from defaults. Leave its one
        // real read to AppLaunchSelection inside the store measurement.
        let selection = resources.rootURL.appendingPathComponent("launch-selection-v1.json")
        let attributes = try FileManager.default.attributesOfItem(atPath: selection.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw PerformanceRequest.Failure.staleSelection
        }
        let caches = PerformanceCaches(root: resources.rootURL)
        self.caches = caches
        cast = PerformanceCastTail(caches: caches, fails: request.fails)
        try caches.validatePrepared(disk: request.disk)
    }

    func storesLoaded(movies: MovieStore, users: UserStore, home: ClubHomeModel) {
        readings.storesFinished()
        let group = AppShellUITestFixture.groupA
        do {
            try PerformanceCollection.validateLoaded(count: request.count, groupID: group,
                movies: movies.movies, backlog: movies.backlogMovies, users: users.users)
            guard movies.currentGroupId == group, users.currentGroupId == group,
                  movies.launchSelection?.current?.memberID == PerformanceCollection.members.first?.id,
                  users.selectedUser?.id == PerformanceCollection.members.first?.id,
                  movies.cacheLoadErrors.isEmpty else { throw PerformanceRequest.Failure.staleSelection }
        } catch {
            fail("Die gespeicherte Sammlung oder die Startauswahl ist ungültig.")
            return
        }
        context = movies.ratingWriteContext
        movieStore = movies
        userStore = users
        readings.record(["watched": Double(movies.movies.count), "backlog": Double(movies.backlogMovies.count),
                         "members": Double(users.users.count)])
        home.didPublishForMeasurement = { [weak self] snapshot in self?.clubPublished(snapshot) }
    }

    func makeStatsModel(context: MovieRatingWriteContext, count: Int) -> StatsViewModel {
        let probe = PerformanceStatistics(fails: request.fails, defaults: resources.defaults,
                                          context: context, watchedCount: count)
        statistics = probe
        probe.onError = { [weak self] in self?.fail($0) }
        probe.onPending = { [weak self] in
            self?.readings.resident("rssStatsBytes")
            self?.pending = true
        }
        return probe.makeModel()
    }

    func released() {
        readings.milestone("releaseMS")
        checkClub()
    }

    private func clubPublished(_ snapshot: ClubHomeSnapshot) {
        guard state == "loading", snapshot.context.writeContext == context,
              snapshot.context.hasPersonalContext,
              snapshot.context.selectedUserID == PerformanceCollection.members.first?.id,
              snapshot.sourceState.isCollectionAvailable, !snapshot.sourceState.isLoading,
              snapshot.watchedMovieCount == PerformanceCollection.watchedCount(request.count),
              snapshot.undatedMovieCount == snapshot.watchedMovieCount / 5 else { return }
        guard snapshot.sourceState.refreshMessage == nil else {
            fail("Der Club meldet einen unvollständigen Datenstand.")
            return
        }
        readings.milestone("clubSnapshotMS")
        checkClub()
    }

    private func checkClub() {
        guard state == "loading", readings.values["releaseMS"] != nil,
              readings.values["clubSnapshotMS"] != nil else { return }
        guard hasPreparedSelection else {
            fail("Gruppen- oder Profilwechsel vor Startfreigabe.")
            return
        }
        readings.resident("rssClubBytes")
        state = "club"
    }

    private var hasPreparedSelection: Bool {
        guard let context, let movieStore, let userStore else { return false }
        return movieStore.ratingWriteContext == context && userStore.currentGroupId == context.groupId
            && userStore.selectedUser?.id == PerformanceCollection.members.first?.id
    }

    func fail(_ message: String) {
        problem = message
        state = "error"
    }

    func finish() async {
        guard pending, state == "club", let statistics, let movieStore else { return }
        state = "measuring"
        do {
            let stats = try await statistics.finish()
            readings.record(stats)
            guard hasPreparedSelection else { throw PerformanceRequest.Failure.staleSelection }
            let credits = try await cast.finish(store: movieStore)
            readings.record(credits)
            // Do not attribute a delayed write from enrichment to the next probe.
            let flush = DispatchTime.now()
            resources.persistence.flushPendingWritesForTesting()
            readings.record(["flushMS": Double(DispatchTime.now().uptimeNanoseconds - flush.uptimeNanoseconds) / 1_000_000])
            let first = try await caches.sample(warm: false)
            readings.record(first)
            let second = try await caches.sample(warm: true)
            for (key, value) in second {
                let prefix = key.hasPrefix("metadata") ? "repeatedDisk" : "warm"
                readings.record([prefix + key.prefix(1).uppercased() + String(key.dropFirst()): value])
            }
            if state == "measuring" { state = "complete" }
        } catch {
            if state != "error" { fail("Statistik- oder Cacheprobe fehlgeschlagen: \(error)") }
        }
    }

    func didScroll() {
        guard state == "complete" else { return }
        guard hasPreparedSelection else {
            fail("Gruppenwechsel während der Messung.")
            return
        }
        readings.resident("rssScrollBytes")
        do {
            let data = try JSONEncoder().encode(readings.values)
            json = String(decoding: data, as: UTF8.self)
            state = "scrolled"
        } catch { fail("Messwerte konnten nicht kodiert werden.") }
    }
}
#endif
