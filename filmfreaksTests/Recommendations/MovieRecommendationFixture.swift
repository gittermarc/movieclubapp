import Foundation
import Testing
@testable import filmfreaks

/// Shared PR03 control case. X=201, Y=202, Z=203, W=204. The second Y
/// within A is deliberately a different poster and has no additional vote.
enum MovieRecommendationFixture {
    private typealias Source = MovieDiscoveryOriginFixture

    static var pages: [[TMDbMovieResult]] {
        [
            [Source.hit(201), Source.hit(202, poster: "/first"), Source.hit(203),
             Source.hit(202, poster: "/repeat")],
            [Source.hit(202, poster: "/other"), Source.hit(204)],
            [Source.hit(204)]
        ]
    }

    static func response(_ pages: [[TMDbMovieResult]],
                         seeds: [Int] = [11, 12, 13],
                         source: MovieDiscoveryOrigin.Source = .recommendations) throws -> MovieDiscoveryResponse {
        try #require(pages.count <= seeds.count)
        var collector = MovieDiscoveryRecommendationPages()
        for (seed, hits) in zip(seeds, pages) {
            let page = TMDbSearchResponse(page: 1, results: hits, total_pages: 1, total_results: hits.count)
            collector.append(page, seed: seed, source: source)
        }
        return try collector.response(seedIDs: seeds, at: Source.now)
    }

    static func taste(_ audience: MovieTasteAudience) throws -> MovieTasteResult {
        let input = try MovieTasteClubFixture.input(MovieTasteClubFixture.history)
        return MovieTasteCalculator.calculate(input, for: audience)
    }
}

extension MovieRankedDiscovery {
    var testedSources: [MovieRecommendationSource] {
        reasons.compactMap { reason in
            guard case .source(let value) = reason else { return nil }
            return value
        }
    }

    var testedMatches: [MovieRecommendationMatch] {
        reasons.compactMap { reason in
            guard case .features(let match) = reason else { return nil }
            return match
        }
    }
}
