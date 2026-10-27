import Foundation

internal extension MovieStore {
    /// Optional goal matching facts use the same bounded endpoint owner as cast.
    /// This API never participates in a domain read or its completion receipts.
    func enrichGoalsMetadata(
        targets: [Movie], types: Set<ViewingCustomGoalType>,
        isCurrent: @escaping @MainActor () -> Bool
    ) async {
        await goalsMetadataEnrichment.enrich(targets: targets, types: types,
                                            store: self, isCurrent: isCurrent)
    }
}

/// Owns one finite active snapshot and at most one merged waiting snapshot.
/// Only explicit view requests add work; applying metadata cannot enqueue more.
@MainActor
final class OptionalGoalsMetadataEnrichmentOwner {
    private final class Consumers {
        var checks: [@MainActor () -> Bool]

        init(_ check: @escaping @MainActor () -> Bool) { checks = [check] }
        var hasCurrent: Bool { checks.contains { $0() } }
    }

    private struct Target {
        let source: Movie
        let sourceID: UUID
        var types: Set<ViewingCustomGoalType>
    }

    private struct Batch {
        let context: OptionalMovieMetadataContext
        let writeContext: MovieRatingWriteContext
        var targets: [UUID: Target]
        let consumers: Consumers

        var hasConsumer: Bool { consumers.hasCurrent }

        mutating func merge(_ other: Batch) {
            consumers.checks.append(contentsOf: other.consumers.checks)
            for (id, incoming) in other.targets {
                if var target = targets[id], target.sourceID == incoming.sourceID {
                    target.types.formUnion(incoming.types)
                    targets[id] = target
                } else {
                    targets[id] = incoming
                }
            }
        }
    }

    private final class Run {
        let id = UUID()
        let context: OptionalMovieMetadataContext
        var active: Batch
        var pending: Batch?
        var task: Task<Void, Never>?

        init(batch: Batch) {
            context = batch.context
            active = batch
        }
    }

    private var current: Run?

    func invalidate() {
        let previous = current
        current = nil
        previous?.task?.cancel()
    }

    func enrich(
        targets: [Movie], types: Set<ViewingCustomGoalType>, store: MovieStore,
        isCurrent: @escaping @MainActor () -> Bool
    ) async {
        let context = store.optionalMetadataContext()
        guard store.optionalMetadataIsCurrent(context), isCurrent(), !Task.isCancelled else { return }
        let allowedTypes = types.intersection([.genre, .keyword, .director])
        guard !allowedTypes.isEmpty else { return }
        var sources: [UUID: Target] = [:]
        for source in targets where source.tmdbId != nil {
            let sourceID = store.optionalMetadataSourceID(movieID: source.id, isBacklog: false)
            guard store.optionalMetadataTargetIsCurrent(
                source: source, isBacklog: false, sourceID: sourceID
            ) else { continue }
            sources[source.id] = Target(source: source, sourceID: sourceID, types: allowedTypes)
        }
        guard !sources.isEmpty else { return }
        let batch = Batch(context: context, writeContext: store.ratingWriteContext,
                          targets: sources, consumers: Consumers(isCurrent))
        let run: Run
        if let running = current, running.context == context {
            run = running
            // The active process has a value snapshot of Batch, so consumer
            // lifetime is shared by reference. A new valid matching window can
            // keep the flight usable after the first window goes away.
            running.active.consumers.checks.append(isCurrent)
            var additions = batch
            additions.targets = additions.targets.filter { id, target in
                guard let active = running.active.targets[id], active.sourceID == target.sourceID else { return true }
                return !active.types.isSuperset(of: target.types)
            }
            if !additions.targets.isEmpty {
                if running.pending != nil { running.pending?.merge(additions) }
                else { running.pending = additions }
            }
        } else {
            run = Run(batch: batch)
            current = run
            run.task = Task { @MainActor [weak self, weak store] in
                guard let self, let store else { return }
                await self.drain(run, store: store)
            }
        }
        await run.task?.value
    }

    private func drain(_ run: Run, store: MovieStore) async {
        // Each iteration removes a finite pending snapshot before its await.
        // There is no retry/self-write trigger and never more than one pending
        // snapshot, even if several windows ask while transports are held.
        while current?.id == run.id, store.optionalMetadataIsCurrent(run.context) {
            await process(run.active, runID: run.id, store: store)
            guard current?.id == run.id else { return }
            guard let pending = run.pending else { break }
            run.pending = nil
            run.active = pending
        }
        if current?.id == run.id { current = nil }
    }

    private func process(_ batch: Batch, runID: UUID, store: MovieStore) async {
        guard current?.id == runID,
              store.optionalMetadataIsCurrent(batch.context), batch.hasConsumer else { return }
        let requests = batch.targets.values.compactMap { target -> OptionalMovieMetadataService.Request? in
            guard let tmdbID = target.source.tmdbId else { return nil }
            return .init(key: .details(tmdbID), sourceID: target.sourceID)
        }
        let observations = await store.optionalMetadataService.results(for: requests) { [weak self, weak store] in
            guard let self, let store else { return false }
            return self.current?.id == runID && store.optionalMetadataIsCurrent(batch.context) && batch.hasConsumer
        }
        guard current?.id == runID,
              store.optionalMetadataIsCurrent(batch.context), batch.hasConsumer else { return }
        var accepted: [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation] = [:]
        var updates: [GoalsMetadataEnrichment.Update] = []
        var types: Set<ViewingCustomGoalType> = []
        for target in batch.targets.values {
            guard let tmdbID = target.source.tmdbId,
                  store.optionalMetadataTargetIsCurrent(source: target.source, isBacklog: false,
                                                       sourceID: target.sourceID),
                  let observation = observations[.init(key: .details(tmdbID), sourceID: target.sourceID)],
                  let payload = observation.payload,
                  case .details(let details) = payload else { continue }
            accepted[.init(key: .details(tmdbID), sourceID: target.sourceID)] = observation
            types.formUnion(target.types)
            updates.append(.init(sourceMovie: target.source,
                                 patch: MovieMetadataLoadedMoviePatch(details: details),
                                 sourceID: target.sourceID, types: target.types))
        }
        store.ingestOptionalMetadataObservations(Array(accepted.values))
        GoalsMetadataEnrichment.apply(updates, types: types, context: batch.writeContext,
                                      movieStore: store, optionalContext: batch.context)
    }
}
