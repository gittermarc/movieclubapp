import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieMetadataLoadContextTests {
    @Test func lateDetailAfterReturningToTheSameGroupCannotPublishOrIngestCredits() async throws {
        let resources = DataSafetyResources(component: "search-detail-late-metadata")
        defer { try? resources.dispose() }
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        ))
        store.currentGroupId = "group-a"
        let context = store.ratingWriteContext
        let gate = SnapshotBuildTestGate()
        var ingestedCredits = 0
        let coordinator = makeCoordinator(
            details: { id in
                await gate.wait()
                return MovieMetadataTestFixtures.makeDetails(id: id)
            },
            ingest: { _, _ in ingestedCredits += 1 }
        )
        let task = Task {
            await coordinator.loadDetails(
                movieID: 42, effectiveRegionCode: "DE",
                isCurrent: { store.ratingWriteContext == context }
            )
        }
        do {
            try await ratingCoordinatorEventually { gate.hasStarted }
            store.currentGroupId = "group-b"
            store.currentGroupId = "group-a"
        } catch {
            gate.release()
            _ = await task.value
            throw error
        }
        gate.release()
        let patch = await task.value
        #expect(patch == nil)
        #expect(coordinator.details == nil)
        #expect(coordinator.recommendations.isEmpty)
        #expect(coordinator.watchProvidersCountry == nil)
        #expect(ingestedCredits == 0)
        #expect(!coordinator.isLoadingDetails && !coordinator.isLoadingWatchProviders)
    }

    @Test func suspendedAndCancelledDetailLoadClearsBusyStateAndCanResume() async throws {
        let gate = SnapshotBuildTestGate()
        let coordinator = makeCoordinator(details: { id in
            await gate.wait()
            return MovieMetadataTestFixtures.makeDetails(id: id)
        })
        let task = Task { await coordinator.loadDetails(movieID: 42, effectiveRegionCode: "DE") }
        do {
            try await ratingCoordinatorEventually { gate.hasStarted }
        } catch {
            gate.release()
            _ = await task.value
            throw error
        }
        task.cancel()
        coordinator.suspendInFlightLoads()
        #expect(!coordinator.isLoadingDetails && !coordinator.isLoadingWatchProviders)
        gate.release()
        let interrupted = await task.value
        #expect(interrupted == nil)
        #expect(coordinator.details == nil)

        let resumed = await coordinator.loadDetails(movieID: 42, effectiveRegionCode: "DE")
        #expect(resumed != nil)
        #expect(coordinator.details?.id == 42)
        #expect(!coordinator.isLoadingDetails && !coordinator.isLoadingWatchProviders)
    }

    @Test func retiredProviderResponseCannotReplaceTheNewRegion() async throws {
        let gate = SnapshotBuildTestGate()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in MovieMetadataTestFixtures.makeDetails(id: id) },
            fetchMovieWatchProviders: { _, region in
                if region == "US" { await gate.wait() }
                return MovieMetadataTestFixtures.makeProviders(link: "https://example.com/\(region ?? "none")")
            }
        ))
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
        _ = await coordinator.loadDetails(movieID: 42, effectiveRegionCode: "DE")
        let task = Task { await coordinator.reloadWatchProvidersIfNeeded(for: 42, effectiveRegionCode: "US") }
        do {
            try await ratingCoordinatorEventually { gate.hasStarted }
        } catch {
            gate.release()
            await task.value
            throw error
        }
        coordinator.suspendInFlightLoads()
        #expect(!coordinator.isLoadingWatchProviders)
        await coordinator.reloadWatchProvidersIfNeeded(for: 42, effectiveRegionCode: "GB")
        gate.release()
        await task.value
        #expect(coordinator.watchProvidersLink?.absoluteString == "https://example.com/GB")
        #expect(coordinator.lastLoadedWatchProvidersRegionCode == "GB")
        #expect(coordinator.details?.id == 42)
        #expect(!coordinator.isLoadingWatchProviders)
    }

    private func makeCoordinator(
        details: @escaping @Sendable (Int) async throws -> TMDbMovieDetails,
        ingest: @escaping @MainActor (TMDbCredits, Date?) -> Void = { _, _ in }
    ) -> MovieMetadataLoadCoordinator {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: details,
            fetchMovieWatchProviders: { _, _ in MovieMetadataTestFixtures.makeProviders() }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: ingest
        ))
    }
}
