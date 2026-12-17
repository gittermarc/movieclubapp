//
//  MovieMetadataLoadCoordinator.swift
//  filmfreaks
//

import Combine
import Foundation

@MainActor
final class MovieMetadataLoadCoordinator: ObservableObject {
    struct Dependencies {
        var repository: TMDbMetadataRepository
        var ingestPopularityFromCredits: @MainActor (TMDbCredits, Date?) -> Void

        static var live: Dependencies {
            Dependencies(
                repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore()),
                ingestPopularityFromCredits: { credits, observedAt in
                    PersonPopularityStore.shared.ingestPopularity(
                        fromCredits: credits.cast,
                        crew: credits.crew,
                        observedAt: observedAt
                    )
                }
            )
        }
    }

    @Published private(set) var details: TMDbMovieDetails?
    @Published private(set) var isLoadingDetails = false
    @Published private(set) var detailsError: String?

    @Published private(set) var watchProvidersCountry: TMDbWatchProvidersCountry?
    @Published private(set) var watchProvidersLink: URL?
    @Published private(set) var isLoadingWatchProviders = false
    @Published private(set) var didLoadWatchProviders = false

    @Published private(set) var collectionDetails: TMDbCollectionDetails?
    @Published private(set) var recommendations: [TMDbMovieResult] = []
    @Published private(set) var recommendationsSource: MovieMetadataRecommendationSource?
    // Missing recommendations in an otherwise usable detail cache are
    // provisional until the existing background refresh has settled.
    @Published private var revalidatingRequestID: UUID?
    var isRevalidatingMetadata: Bool { revalidatingRequestID == fullLoadRequestID }

    let dependencies: Dependencies
    private(set) var fullLoadRequestID = UUID()
    private(set) var providersRequestID = UUID()
    private(set) var lastLoadedMovieID: Int?
    private(set) var lastLoadedWatchProvidersRegionCode: String?

    init(dependencies: Dependencies? = nil) {
        self.dependencies = dependencies ?? .live
    }

    func loadDetails(
        for movie: Movie, effectiveRegionCode: String,
        isCurrent: @escaping @MainActor () -> Bool = { true }
    ) async -> MovieMetadataLoadedMoviePatch? {
        await loadDetails(movieID: movie.tmdbId, effectiveRegionCode: effectiveRegionCode, isCurrent: isCurrent)
    }

    func loadDetails(
        for result: TMDbMovieResult, effectiveRegionCode: String,
        isCurrent: @escaping @MainActor () -> Bool = { true }
    ) async -> MovieMetadataLoadedMoviePatch? {
        await loadDetails(movieID: result.id, effectiveRegionCode: effectiveRegionCode, isCurrent: isCurrent)
    }

    func loadDetails(
        movieID: Int?, effectiveRegionCode: String,
        isCurrent: @escaping @MainActor () -> Bool = { true }
    ) async -> MovieMetadataLoadedMoviePatch? {
        guard let movieID, isCurrent(), !Task.isCancelled else { return nil }

        let requestID = UUID()
        fullLoadRequestID = requestID
        let providersID = UUID()
        providersRequestID = providersID
        beginFullLoad()
        defer {
            if fullLoadRequestID == requestID { isLoadingDetails = false }
            if providersRequestID == providersID { isLoadingWatchProviders = false }
        }

        let profile = MovieMetadataRequestProfile.detailPage(regionCode: effectiveRegionCode)
        if let cached = await dependencies.repository.cachedMetadata(for: movieID, profile: profile), cached.freshness.isUsable {
            guard canPublishFullLoad(requestID, isCurrent: isCurrent) else { return nil }
            applyRepositoryResult(
                cached,
                movieId: movieID,
                effectiveRegionCode: effectiveRegionCode
            )

            if cached.freshness.shouldRevalidate {
                revalidatingRequestID = requestID
                scheduleMetadataRefresh(
                    movieID: movieID, effectiveRegionCode: effectiveRegionCode,
                    requestID: requestID, providersID: providersID, isCurrent: isCurrent
                )
            }

            return MovieMetadataLoadedMoviePatch(details: cached.response.details)
        }

        guard canPublishFullLoad(requestID, isCurrent: isCurrent) else { return nil }
        do {
            let result = try await dependencies.repository.refreshMetadata(for: movieID, profile: profile)
            guard canPublishFullLoad(requestID, isCurrent: isCurrent) else { return nil }
            applyRepositoryResult(
                result,
                movieId: movieID,
                effectiveRegionCode: effectiveRegionCode
            )
            return MovieMetadataLoadedMoviePatch(details: result.response.details)
        } catch TMDbError.missingAPIKey {
            guard canPublishFullLoad(requestID, isCurrent: isCurrent) else { return nil }
            applyFullLoadFailure(
                errorMessage: "TMDb API-Key fehlt. Bitte TMDB_API_KEY in der Info.plist setzen."
            )
            return nil
        } catch {
            guard canPublishFullLoad(requestID, isCurrent: isCurrent) else { return nil }
            applyFullLoadFailure(errorMessage: "Fehler beim Laden der Filmdetails.")
            return nil
        }
    }

    func reloadWatchProvidersIfNeeded(
        for movieId: Int?, effectiveRegionCode: String,
        isCurrent: @escaping @MainActor () -> Bool = { true }
    ) async {
        guard isCurrent(), !Task.isCancelled,
              shouldReloadWatchProviders(movieId: movieId, effectiveRegionCode: effectiveRegionCode),
              let movieId else {
            return
        }

        let requestID = UUID()
        providersRequestID = requestID
        beginWatchProvidersReload()
        defer {
            if providersRequestID == requestID { isLoadingWatchProviders = false }
        }

        if let cached = await dependencies.repository.cachedWatchProviders(
            for: movieId,
            regionCode: effectiveRegionCode
        ), cached.freshness.isUsable {
            guard canPublishProviders(requestID, isCurrent: isCurrent) else { return }
            applyWatchProvidersSuccess(
                providersCountry: cached.value,
                movieId: movieId,
                effectiveRegionCode: effectiveRegionCode
            )
            if cached.freshness.shouldRevalidate {
                scheduleWatchProvidersRefresh(
                    movieID: movieId, effectiveRegionCode: effectiveRegionCode,
                    requestID: requestID, isCurrent: isCurrent
                )
            }
            return
        }

        guard canPublishProviders(requestID, isCurrent: isCurrent) else { return }
        do {
            let providers = try await dependencies.repository.refreshWatchProviders(
                for: movieId,
                regionCode: effectiveRegionCode
            )
            guard canPublishProviders(requestID, isCurrent: isCurrent) else { return }
            applyWatchProvidersSuccess(
                providersCountry: providers.value,
                movieId: movieId,
                effectiveRegionCode: effectiveRegionCode
            )
        } catch {
            guard canPublishProviders(requestID, isCurrent: isCurrent) else { return }
            applyWatchProvidersFailure()
        }
    }

    /// Repository requests may be shared. Retire this consumer without stopping
    /// another consumer's request, and allow its next appearance to resume.
    func suspendInFlightLoads() {
        if isLoadingDetails {
            fullLoadRequestID = UUID()
            isLoadingDetails = false
        }
        if isLoadingWatchProviders {
            providersRequestID = UUID()
            isLoadingWatchProviders = false
        }
    }

    func canPublishFullLoad(_ requestID: UUID, isCurrent: @MainActor () -> Bool) -> Bool {
        fullLoadRequestID == requestID && !Task.isCancelled && isCurrent()
    }

    func finishMetadataRefresh(_ requestID: UUID) {
        if revalidatingRequestID == requestID { revalidatingRequestID = nil }
    }

    func canPublishProviders(_ requestID: UUID, isCurrent: @MainActor () -> Bool) -> Bool {
        providersRequestID == requestID && !Task.isCancelled && isCurrent()
    }

    func shouldReloadWatchProviders(movieId: Int?, effectiveRegionCode: String) -> Bool {
        guard let movieId else { return false }
        if isLoadingWatchProviders { return false }
        if !didLoadWatchProviders { return true }
        if lastLoadedMovieID != movieId { return true }
        return lastLoadedWatchProvidersRegionCode != effectiveRegionCode
    }

    private func beginFullLoad() {
        details = nil
        collectionDetails = nil
        recommendations = []
        recommendationsSource = nil
        isLoadingDetails = true
        detailsError = nil
        beginWatchProvidersReload()
    }

    private func beginWatchProvidersReload() {
        isLoadingWatchProviders = true
        didLoadWatchProviders = false
        watchProvidersCountry = nil
        watchProvidersLink = nil
    }

    func applyRepositoryResult(
        _ result: MovieMetadataRepositoryResult,
        movieId: Int,
        effectiveRegionCode: String
    ) {
        if let credits = result.response.details.credits {
            dependencies.ingestPopularityFromCredits(credits, result.detailsObservedAt)
        }

        applyFullLoadSuccess(
            details: result.response.details,
            providersCountry: result.response.watchProvidersCountry,
            collectionDetails: result.response.collectionDetails,
            recommendations: result.response.recommendations,
            recommendationsSource: result.response.recommendationsSource,
            movieId: movieId,
            effectiveRegionCode: effectiveRegionCode
        )
    }

    private func applyFullLoadSuccess(
        details: TMDbMovieDetails,
        providersCountry: TMDbWatchProvidersCountry?,
        collectionDetails: TMDbCollectionDetails?,
        recommendations: [TMDbMovieResult],
        recommendationsSource: MovieMetadataRecommendationSource?,
        movieId: Int,
        effectiveRegionCode: String
    ) {
        self.details = details
        self.collectionDetails = collectionDetails
        self.recommendations = recommendations
        self.recommendationsSource = recommendationsSource
        detailsError = nil
        applyWatchProvidersSuccess(
            providersCountry: providersCountry,
            movieId: movieId,
            effectiveRegionCode: effectiveRegionCode
        )
        isLoadingDetails = false
    }

    private func applyFullLoadFailure(errorMessage: String) {
        collectionDetails = nil
        recommendations = []
        recommendationsSource = nil
        detailsError = errorMessage
        isLoadingDetails = false
        applyWatchProvidersFailure()
    }

    func applyWatchProvidersSuccess(
        providersCountry: TMDbWatchProvidersCountry?,
        movieId: Int,
        effectiveRegionCode: String
    ) {
        watchProvidersCountry = providersCountry
        if let linkString = providersCountry?.link {
            watchProvidersLink = URL(string: linkString)
        } else {
            watchProvidersLink = nil
        }
        isLoadingWatchProviders = false
        didLoadWatchProviders = true
        lastLoadedMovieID = movieId
        lastLoadedWatchProvidersRegionCode = effectiveRegionCode
    }

    private func applyWatchProvidersFailure() {
        isLoadingWatchProviders = false
        didLoadWatchProviders = true
    }

}
