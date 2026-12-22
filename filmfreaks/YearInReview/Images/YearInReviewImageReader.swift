import Foundation

/// Only a positive, usable record for the exact movie may supply a second
/// local path. No network client is available to this reader.
nonisolated struct YearInReviewImageReader: Sendable {
    let images: ImageCacheStore
    let metadata: TMDbMetadataCacheFileStore
    let now: @Sendable () -> Date

    @concurrent
    func read(_ evidence: YearInReviewImageEvidence,
              spec: YearInReviewImageSpec) async throws -> YearInReviewImageLookup {
        try Task.checkCancellation()
        if case .portrait(let personID) = spec.kind, !evidence.includesPerson(personID) {
            return YearInReviewImageLookup()
        }
        let epoch = try await images.localReadEpoch()
        let declared = spec.kind == .poster ? evidence.posterPath : nil
        if let declared {
            let poster = try await images.localPreparedImage(
                for: spec.posterURLs(path: declared), target: spec.target, expectedEpoch: epoch
            )
            if let poster { return YearInReviewImageLookup(poster) }
            guard try await images.localReadEpoch() == epoch else { throw CancellationError() }
        }

        guard let id = evidence.tmdbID, id > 0 else { return YearInReviewImageLookup(poster: declared) }
        try Task.checkCancellation()
        let details = try await metadata.reviewImageDetails(movieID: id, now: now(), source: images.source)
        guard try await images.localReadEpoch() == epoch else { throw CancellationError() }
        guard let details else { return YearInReviewImageLookup(poster: declared) }

        let urls = try spec.detailURLs(details, excludingPoster: declared)
        guard !urls.isEmpty else { return YearInReviewImageLookup(poster: declared) }
        let bitmap = try await images.localPreparedImage(for: urls, target: spec.target, expectedEpoch: epoch)
        if case .portrait(let personID) = spec.kind {
            guard try await images.localReadEpoch() == epoch else { throw CancellationError() }
            let source = YearInReviewPortraitSource(id: personID, path: urls.first?.lastPathComponent)
            return YearInReviewImageLookup(bitmap, portrait: source)
        }
        let path = spec.kind == .poster ? declared ?? details.poster_path : nil
        return YearInReviewImageLookup(bitmap, poster: path)
    }
}

private extension TMDbMetadataCacheFileStore {
    /// Recheck in the file actor, including when a queued reader was cancelled
    /// or the process switched to isolation after the image cache check.
    func reviewImageDetails(movieID: Int, now: Date, source: ImageDataSource) throws -> TMDbMovieDetails? {
        try Task.checkCancellation()
        try source.checkAccess()
        guard let read = try? readRetainingBytes(
            TMDbMovieDetails.self, for: .movieDetails(movieID: movieID), now: now
        ), read.freshness.isUsable, !read.entry.isNegative, read.entry.createdAt <= now,
           let details = read.payload, details.id == movieID else { return nil }
        return details
    }
}

/// Resolve evidence only for a locally authorized film and the original month.
@MainActor
struct YearInReviewLocalImageJob {
    let request: YearInReviewImageRequest
    let month: Int?
    let context: YearInReviewImageContext
    let catalog: YearInReviewImageCatalog
    let scope: PosterImageScope

    func read(using client: YearInReviewImageClient) async throws -> YearInReviewImageLookup? {
        guard !Task.isCancelled, scope.isCurrent() else { return nil }
        let ids = request.filmIDs
        let rows = try await catalog.evidence(
            for: Set(ids), year: context.year, perspective: context.perspective,
            memberID: context.memberID, month: month, personID: request.personID, role: request.role
        )
        guard rows.count == ids.count, !Task.isCancelled, scope.isCurrent() else { return nil }
        guard request.role != nil else {
            guard let row = rows[request.filmID] else { return nil }
            return try await client.lookup(row, request.spec)
        }
        guard context.perspective == .personal, let person = request.personID else { return nil }
        // Prefer a cached photo from any of the three films over downloading
        // a known but uncached file from the first film.
        var knownPath: String?
        for id in ids {
            guard !Task.isCancelled, scope.isCurrent(), let row = rows[id],
                  row.includesPerson(person) else { return nil }
            let result = try await client.lookup(row, request.spec)
            guard !Task.isCancelled, scope.isCurrent() else { return nil }
            if result.bitmap != nil { return result }
            if knownPath == nil, result.portrait?.id == person {
                knownPath = YearInReviewImagePath.checked(result.portrait?.path)
            }
        }
        return YearInReviewImageLookup(portrait: YearInReviewPortraitSource(id: person, path: knownPath))
    }
}
