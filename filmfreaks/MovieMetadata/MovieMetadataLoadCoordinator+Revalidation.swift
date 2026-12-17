import Foundation

@MainActor
extension MovieMetadataLoadCoordinator {
    func scheduleMetadataRefresh(
        movieID: Int, effectiveRegionCode: String, requestID: UUID, providersID: UUID,
        isCurrent: @escaping @MainActor () -> Bool
    ) {
        Task { [weak self] in
            defer { self?.finishMetadataRefresh(requestID) }
            await self?.refreshMetadataIfStillCurrent(
                movieID: movieID,
                effectiveRegionCode: effectiveRegionCode,
                requestID: requestID, providersID: providersID, isCurrent: isCurrent
            )
        }
    }

    func scheduleWatchProvidersRefresh(
        movieID: Int, effectiveRegionCode: String, requestID: UUID,
        isCurrent: @escaping @MainActor () -> Bool
    ) {
        Task { [weak self] in
            await self?.refreshWatchProvidersIfStillCurrent(
                movieID: movieID,
                effectiveRegionCode: effectiveRegionCode,
                requestID: requestID, isCurrent: isCurrent
            )
        }
    }

    private func refreshMetadataIfStillCurrent(
        movieID: Int, effectiveRegionCode: String, requestID: UUID, providersID: UUID,
        isCurrent: @escaping @MainActor () -> Bool
    ) async {
        guard canPublishFullLoad(requestID, isCurrent: isCurrent), providersRequestID == providersID else { return }
        do {
            let result = try await dependencies.repository.refreshMetadata(
                for: movieID,
                profile: .detailPage(regionCode: effectiveRegionCode)
            )
            guard canPublishFullLoad(requestID, isCurrent: isCurrent), providersRequestID == providersID,
                  lastLoadedMovieID == movieID,
                  lastLoadedWatchProvidersRegionCode == effectiveRegionCode else {
                return
            }
            applyRepositoryResult(
                result,
                movieId: movieID,
                effectiveRegionCode: effectiveRegionCode
            )
        } catch {
            return
        }
    }

    private func refreshWatchProvidersIfStillCurrent(
        movieID: Int, effectiveRegionCode: String, requestID: UUID,
        isCurrent: @escaping @MainActor () -> Bool
    ) async {
        guard canPublishProviders(requestID, isCurrent: isCurrent) else { return }
        do {
            let providers = try await dependencies.repository.refreshWatchProviders(
                for: movieID,
                regionCode: effectiveRegionCode
            )
            guard canPublishProviders(requestID, isCurrent: isCurrent), lastLoadedMovieID == movieID,
                  lastLoadedWatchProvidersRegionCode == effectiveRegionCode else {
                return
            }
            applyWatchProvidersSuccess(
                providersCountry: providers.value,
                movieId: movieID,
                effectiveRegionCode: effectiveRegionCode
            )
        } catch {
            return
        }
    }
}
