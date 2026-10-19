import Foundation

extension StatsViewModel {
    func startUpdate(_ inputs: Inputs, generation: Int) {
        let debounce = debounceNanos
        let builder = snapshotBuilder
        let sorter = actorSorter
        let popularity = popularityClient
        let limit = actorsPopularitySortLimit
        let actors = actorsModel
        updateTask = Task { @MainActor [weak self] in
            defer { self?.finishUpdate(generation: generation) }
            try? await Task.sleep(nanoseconds: debounce)
            guard !Task.isCancelled, self?.accepts(inputs, generation: generation) == true else { return }

            let localActors: [ActorEntry]
            do {
                // Snapshotting the existing cache never starts a person request.
                let cached = popularity.snapshot()
                let local = await Task.detached(priority: .userInitiated) {
                    var result = await builder(inputs)
                    result.actorsByCountRaw = sorter(result.actorsByCountRaw, cached)
                    return result
                }.value
                guard !Task.isCancelled, self?.accepts(inputs, generation: generation) == true else { return }
                self?.publishLocal(local, popularity: cached, inputs: inputs, generation: generation)
                localActors = local.actorsByCountRaw
            }

            let ids = StatsActorPopularitySelection.personIDs(from: localActors, visibleLimit: limit)
            guard !ids.isEmpty else { return }
            actors.beginLoading(generation: generation)
            let outcome: StatsPopularityClient.Outcome
            do {
                outcome = try await popularity.preload(ids)
            } catch {
                guard !Task.isCancelled, !(error is CancellationError) else { return }
                outcome = .incomplete
            }
            guard !Task.isCancelled, self?.accepts(inputs, generation: generation) == true else { return }
            let updated = popularity.snapshot()
            let sorted = await Task.detached(priority: .userInitiated) {
                sorter(localActors, updated)
            }.value
            guard !Task.isCancelled, self?.accepts(inputs, generation: generation) == true else { return }
            actors.complete(sorted, popularity: updated, outcome: outcome, generation: generation)
        }
    }
}
