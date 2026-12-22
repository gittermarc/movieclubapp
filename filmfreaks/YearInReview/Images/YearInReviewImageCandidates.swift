import Foundation

nonisolated extension YearInReviewImageSpec {
    /// Only known public URL keys. Prefer a sufficiently large variant and
    /// still accept a smaller local copy when the requested size is absent.
    private func ordered<Width>(_ sizes: [(Int, Width)]) -> [Width] {
        let large = sizes.filter { $0.0 >= target.width }
        let small = sizes.filter { $0.0 < target.width }
        return large.map { $0.1 } + small.reversed().map { $0.1 }
    }

    func posterURLs(path: String) -> [URL] {
        let widths: [MovieMetadataPresentation.PosterWidth] = ordered([
            (92, .w92), (185, .w185), (342, .w342), (500, .w500)
        ])
        return widths.compactMap { MovieMetadataPresentation.posterURL(path: path, width: $0) }
    }

    func detailURLs(_ details: TMDbMovieDetails, excludingPoster: String?) throws -> [URL] {
        switch kind {
        case .poster:
            guard let path = YearInReviewImagePath.checked(details.poster_path),
                  path != excludingPoster else { return [] }
            return posterURLs(path: path)
        case .backdrop:
            return try backdropURLs(details)
        case .portrait(let personID):
            // Only TMDbCast carries profile_path, including for a director
            // who also appears in these cached details under the same ID.
            for person in details.credits?.cast ?? [] {
                try Task.checkCancellation()
                guard person.id == personID,
                      let path = YearInReviewImagePath.checked(person.profile_path) else { continue }
                return portraitURLs(path: path)
            }
            return []
        }
    }

    func portraitURLs(path: String) -> [URL] {
        guard case .portrait = kind, let path = YearInReviewImagePath.checked(path) else { return [] }
        let widths: [MovieMetadataPresentation.ImageWidth] = ordered([
            (92, .w92), (185, .w185), (500, .w500)
        ])
        return widths.compactMap { MovieMetadataPresentation.imageURL(path: path, width: $0) }
    }

    /// Probe at most the declared path and the best distinct safe alternate.
    /// Rank the cached image list once, independently of the size variants.
    private func backdropURLs(_ details: TMDbMovieDetails) throws -> [URL] {
        let widths: [MovieMetadataPresentation.BackdropWidth] = ordered([
            (300, .w300), (780, .w780), (1280, .w1280)
        ])
        let primary = YearInReviewImagePath.checked(details.backdrop_path)
        var paths = [String]()
        if let primary { paths.append(primary) }
        if let images = details.images {
            let alternatives = try images.backdrops.filter { image in
                try Task.checkCancellation()
                guard let path = YearInReviewImagePath.checked(image.file_path) else { return false }
                return path != primary
            }
            let safe = TMDbMovieImagesResponse(backdrops: alternatives, logos: [], posters: [])
            if let best = MovieMetadataPresentation.bestBackdropURL(
                backdropPath: nil, images: safe, width: .w780
            ), let path = YearInReviewImagePath.checked(best.lastPathComponent) {
                paths.append(path)
            }
        }
        return paths.flatMap { path in
            (widths + [.original]).compactMap { MovieMetadataPresentation.backdropURL(path: path, width: $0) }
        }
    }
}
