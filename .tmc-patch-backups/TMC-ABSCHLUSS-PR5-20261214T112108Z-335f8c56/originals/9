import Foundation

/// Captured before scheduling; never reconstructed from the current session
/// after an await. Repair generation also protects repair/cancel round trips.
nonisolated struct OptionalMovieMetadataContext: Equatable, Hashable, Sendable {
    let writeContext: MovieRatingWriteContext
    let runtimeID: UUID
    let routingRevision: UUID
    let generationID: UUID

    func hash(into hasher: inout Hasher) {
        hasher.combine(writeContext.groupId)
        hasher.combine(writeContext.activationID)
        hasher.combine(runtimeID)
        hasher.combine(routingRevision)
        hasher.combine(generationID)
    }
}

internal extension MovieStore {
    func optionalMetadataContext() -> OptionalMovieMetadataContext {
        OptionalMovieMetadataContext(
            writeContext: ratingWriteContext, runtimeID: cloudRefreshRuntimeID,
            routingRevision: GroupContextStore.revision(defaults: defaults),
            generationID: optionalMetadataGenerationID
        )
    }

    func optionalMetadataIsCurrent(_ context: OptionalMovieMetadataContext) -> Bool {
        optionalMetadataIsAllowed() && optionalMetadataContext() == context
            && !isRepairingMovieCache && cacheLoadErrors[groupKey(currentGroupId)] == nil
    }

    func invalidateOptionalMovieMetadata() {
        optionalMetadataGenerationID = UUID()
        castMetadataEnrichment.invalidate()
        goalsMetadataEnrichment.invalidate()
    }

    func optionalMetadataSourceID(movieID: UUID, isBacklog: Bool) -> UUID {
        // A missing source cannot pass the target check; give it no reusable receipt.
        optionalMetadataSources.sourceID(movieID: movieID, isBacklog: isBacklog) ?? UUID()
    }

    func optionalMetadataTargetIsCurrent(source: Movie, isBacklog: Bool, sourceID: UUID) -> Bool {
        let list = isBacklog ? backlogMovies : movies
        guard optionalMetadataSources.sourceID(movieID: source.id, isBacklog: isBacklog) == sourceID,
              let current = list.first(where: { $0.id == source.id }),
              current.tmdbId == source.tmdbId, current.groupId == source.groupId else { return false }
        // A transient duplicate during a list transfer is not a surviving original source.
        let otherList = isBacklog ? movies : backlogMovies
        return !otherList.contains(where: { $0.id == source.id })
    }

    func ingestOptionalMetadataObservations(_ observations: [OptionalMovieMetadataService.Observation]) {
        for observation in observations {
            let seeds = observation.popularitySeeds
            if !seeds.isEmpty { optionalMetadataSeedSink(seeds, observation.observedAt) }
        }
    }

    func scheduleOptionalCastEnrichment() {
        guard automaticallyEnrichMovieMetadata else { return }
        castMetadataEnrichment.schedule(store: self)
    }

    /// Kept as an explicit, awaitable optional operation. Domain refreshes use
    /// only scheduleOptionalCastEnrichment and never await this tail.
    func migrateCastDataIfNeeded() async {
        castMetadataEnrichment.schedule(store: self)
        await castMetadataEnrichment.waitForCurrentRun()
    }
}
