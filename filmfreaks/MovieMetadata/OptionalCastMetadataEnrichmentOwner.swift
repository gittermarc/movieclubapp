import Foundation

/// One finite active snapshot and one merged pending snapshot per activation.
/// Only init/successful reads or an explicit call submit work; our writes do not.
@MainActor
final class OptionalCastMetadataEnrichmentOwner {
    private final class Run {
        let id = UUID()
        let context: OptionalMovieMetadataContext
        var covered = Set<UUID>()
        var pending: [UUID: OptionalCastMetadataTarget] = [:]
        var task: Task<Void, Never>?

        init(context: OptionalMovieMetadataContext) { self.context = context }
    }
    private var run: Run?

    func invalidate() { run = nil }

    func schedule(store: MovieStore) {
        let context = store.optionalMetadataContext()
        guard store.optionalMetadataIsCurrent(context) else { return }
        let targets = OptionalCastMetadataTarget.snapshot(store: store)
        guard !targets.isEmpty else { return }
        if let run, run.context == context {
            for target in targets where !run.covered.contains(target.castID) {
                run.pending[target.castID] = target
            }
            return
        }
        let next = Run(context: context)
        for target in targets { next.pending[target.castID] = target }
        run = next
        next.task = Task { [weak self, weak store] in
            guard let self, let store else { return }
            await self.drain(next, store: store)
            // An old noncancellable request must never clear its successor.
            if self.run?.id == next.id { self.run = nil }
        }
    }

    func waitForCurrentRun() async { await run?.task?.value }

    private func drain(_ active: Run, store: MovieStore) async {
        while run?.id == active.id, store.optionalMetadataIsCurrent(active.context),
              !active.pending.isEmpty {
            let targets = active.pending.values.sorted { $0.source.id.uuidString < $1.source.id.uuidString }
            active.pending.removeAll()
            active.covered.formUnion(targets.map(\.castID))
            let observations = await store.optionalMetadataService.results(
                for: targets.map(\.request),
                isCurrent: { [weak self, weak store] in
                    guard let self, let store else { return false }
                    return self.run?.id == active.id && store.optionalMetadataIsCurrent(active.context)
                }
            )
            guard run?.id == active.id, store.optionalMetadataIsCurrent(active.context),
                  !Task.isCancelled else { return }
            apply(observations, targets: targets, store: store)
        }
    }

    private func apply(
        _ observations: [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation],
        targets: [OptionalCastMetadataTarget], store: MovieStore
    ) {
        // Failed requests already have service receipts. Only successful credits,
        // including empty cast with crew seeds, require live source validation.
        var successes = 0
        for observation in observations.values {
            guard case .credits(_)? = observation.payload else { continue }
            successes += 1
            if successes == 2 { break }
        }
        guard successes > 0 else { return }
        var watched = store.movies
        var backlog = store.backlogMovies
        let positions = successes > 1 ? OptionalMovieMetadataPositions(watched: watched, backlog: backlog) : nil
        var seedObservations: [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation] = [:]
        for target in targets {
            let request = target.request
            guard let observation = observations[request], case .credits(let credits)? = observation.payload,
                  let index = target.currentIndex(store: store, positions: positions) else { continue }
            seedObservations[request] = observation
            // Successful empty credits are evidence for cooldown, never a command
            // to erase the useful legacy names already on the movie.
            guard !credits.cast.isEmpty else { continue }
            let cast = credits.cast.prefix(30).map { CastMember(personId: $0.id, name: $0.name) }
            if target.isBacklog {
                backlog[index].cast = cast
            } else {
                watched[index].cast = cast
            }
        }
        // Existing didSet/journal boundaries remain authoritative (including
        // rejection on journal failure); no cloud-update suppression is used.
        if watched != store.movies { store.movies = watched }
        if backlog != store.backlogMovies { store.backlogMovies = backlog }
        store.ingestOptionalMetadataObservations(Array(seedObservations.values))
    }
}
