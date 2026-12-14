import Foundation
import Combine

#if DEBUG
@MainActor
protocol StatsUpdateObserver: AnyObject {
    func acceptedUpdate(generation: Int)
    func publishedLocal(generation: Int)
    func finishedUpdate(generation: Int)
}
#endif

@MainActor
final class StatsViewModel: ObservableObject {
    typealias UserStats = StatsUserStats
    typealias Snapshot = StatsSnapshot
    typealias SnapshotBuilder = @Sendable (Inputs) async -> Snapshot
    typealias ActorSorter = @Sendable ([ActorEntry], [Int: Double]) -> [ActorEntry]

    nonisolated struct Inputs: Equatable, Sendable {
        var movies: [Movie]
        var users: [User]
        var ratingDisplayMode: RatingDisplayMode
        var selectedRange: StatsTimeRange
        var selectedLocationFilter: String?
        var context: MovieRatingWriteContext
    }

    @Published private(set) var snapshot: Snapshot = .empty
    @Published private(set) var snapshotContext: MovieRatingWriteContext?
    let actorsModel = StatsActorsModel()

    #if DEBUG
    weak var updateObserver: (any StatsUpdateObserver)?
    #endif

    let debounceNanos: UInt64
    let actorsPopularitySortLimit: Int
    let snapshotBuilder: SnapshotBuilder
    let actorSorter: ActorSorter
    let popularityClient: StatsPopularityClient

    var updateTask: Task<Void, Never>?
    var buildGeneration = 0
    var lastInputs: Inputs?
    var snapshotInputs: Inputs?
    var requestIsCurrent: @MainActor () -> Bool = { false }

    init(debounceNanos: UInt64 = 200_000_000, actorsPopularitySortLimit: Int = 50,
         snapshotBuilder: SnapshotBuilder? = nil, actorSorter: ActorSorter? = nil,
         popularityClient: StatsPopularityClient = .live) {
        self.debounceNanos = debounceNanos
        self.actorsPopularitySortLimit = actorsPopularitySortLimit
        self.snapshotBuilder = snapshotBuilder ?? { inputs in
            StatsSnapshotBuilder.computeSnapshot(movies: inputs.movies, users: inputs.users,
                ratingDisplayMode: inputs.ratingDisplayMode, selectedRange: inputs.selectedRange,
                selectedLocationFilter: inputs.selectedLocationFilter)
        }
        self.actorSorter = actorSorter ?? { actors, popularity in
            StatsSnapshotBuilder.sortActors(actors: actors, popularityByPersonId: popularity)
        }
        self.popularityClient = popularityClient
    }

    func update(movies: [Movie], users: [User], ratingDisplayMode: RatingDisplayMode,
                selectedRange: StatsTimeRange, selectedLocationFilter: String?, context: MovieRatingWriteContext) {
        update(Inputs(movies: movies, users: users, ratingDisplayMode: ratingDisplayMode,
            selectedRange: selectedRange, selectedLocationFilter: selectedLocationFilter, context: context))
    }

    /// Both publication stages and synchronous rendering use these live gates,
    /// including the interval before SwiftUI schedules the next input task.
    func update(_ inputs: Inputs, contextIsCurrent: @escaping @MainActor () -> Bool = { true },
                inputsAreCurrent: @escaping @MainActor () -> Bool = { true }) {
        guard contextIsCurrent(), inputsAreCurrent() else { return }
        if lastInputs == inputs, requestIsCurrent(), updateTask != nil || snapshotInputs == inputs { return }

        updateTask?.cancel()
        buildGeneration += 1
        let generation = buildGeneration
        #if DEBUG
        updateObserver?.acceptedUpdate(generation: generation)
        #endif
        lastInputs = inputs
        requestIsCurrent = { contextIsCurrent() && inputsAreCurrent() }
        snapshotInputs = nil
        snapshotContext = nil
        snapshot = .empty
        actorsModel.prepare(inputs: inputs, generation: generation, isCurrent: { [weak self] in
            self?.accepts(inputs, generation: generation) == true
        })
        startUpdate(inputs, generation: generation)
    }

    func snapshot(for context: MovieRatingWriteContext) -> Snapshot {
        snapshotContext == context && requestIsCurrent() ? snapshot : .empty
    }

    func snapshot(for inputs: Inputs) -> Snapshot {
        snapshotInputs == inputs && snapshotContext == inputs.context && requestIsCurrent() ? snapshot : .empty
    }

    func phase(for inputs: Inputs) -> StatsSnapshotPhase {
        guard snapshotInputs == inputs, requestIsCurrent() else { return .calculating }
        return snapshot.filteredMovies.isEmpty ? .empty : .available
    }

    func accepts(_ inputs: Inputs, generation: Int) -> Bool {
        buildGeneration == generation && lastInputs == inputs && requestIsCurrent()
    }

    func publishLocal(_ snapshot: Snapshot, popularity: [Int: Double], inputs: Inputs, generation: Int) {
        guard accepts(inputs, generation: generation) else { return }
        actorsModel.publishLocal(snapshot.actorsByCountRaw, popularity: popularity, generation: generation)
        snapshotInputs = inputs
        snapshotContext = inputs.context
        self.snapshot = snapshot
        #if DEBUG
        updateObserver?.publishedLocal(generation: generation)
        #endif
    }

    func finishUpdate(generation: Int) {
        guard buildGeneration == generation else { return }
        updateTask = nil
        actorsModel.finishLoading(generation: generation)
        #if DEBUG
        updateObserver?.finishedUpdate(generation: generation)
        #endif
    }

    static func contextualUsers(_ users: [User], userGroupId: String?, context: MovieRatingWriteContext) -> [User] {
        guard CloudKitRouting.normalizedGroupId(userGroupId)
                == CloudKitRouting.normalizedGroupId(context.groupId) else { return [] }
        return users
    }
}
