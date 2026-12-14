#if DEBUG
import Foundation

@MainActor
struct PerformanceStatsExpectation {
    let context: MovieRatingWriteContext
    let watchedCount: Int
    let fails: Bool

    var finalPhase: StatsActorsPresentation.Phase { fails ? .unavailable : .complete }

    func matches(_ model: StatsViewModel, generation: Int?, phase: StatsActorsPresentation.Phase) -> Bool {
        guard model.buildGeneration == generation, let inputs = model.snapshotInputs,
              inputs.context == context, inputs.selectedRange == .all,
              inputs.selectedLocationFilter == nil, inputs.movies.count == watchedCount,
              model.phase(for: inputs) == .available,
              model.actorsModel.value(for: inputs).phase == phase else { return false }

        // Even the .all range excludes movies with an unknown watched date.
        let snapshot = model.snapshot(for: inputs)
        let dated = inputs.movies.lazy.filter { $0.watchedDate != nil }
        return snapshot.filteredMovies.elementsEqual(dated, by: { $0.id == $1.id })
            && snapshot.totalRatingsCount == dated.reduce(0) { $0 + $1.ratings.count }
            && snapshot.moviesPerMonth.reduce(0) { $0 + $1.count } == dated.count
    }

    func hasRecords(_ store: PersonPopularityStore, for ids: [Int]) -> Bool {
        guard !ids.isEmpty, ids.count == store.records.count else { return false }
        return ids.allSatisfy { id in
            fails ? store.records[id]?.isFailure == true : store.isFreshSuccess(for: id)
        }
    }
}
#endif
