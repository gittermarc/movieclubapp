#if DEBUG
import Foundation

/// Only the opt-in, isolated shell uses these local search/discovery responses.
@MainActor
enum AppShellUITestDiscoveryData {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && (ProcessInfo.processInfo.arguments.contains("-shell-ui-discovery-refinement")
                || AppShellUITestDiscoveryProgress.isEnabled)
    }

    static func search(page: Int) -> TMDbSearchResponse {
        TMDbSearchResponse(page: page, results: results(start: (page - 1) * 8),
                           total_pages: 2, total_results: 16)
    }

    static func shelves(request: MovieDiscoveryRequest) -> MovieDiscoveryLoadResult {
        MovieDiscoveryLoadResult(shelves: [
            MovieDiscoveryShelf(kind: .popular,
                results: MovieDiscoveryResultFilter.filteredResults(results(start: 0), request: request),
                lastUpdated: Date(timeIntervalSince1970: 1_700_000_000)),
            MovieDiscoveryShelf(kind: .topRated,
                results: MovieDiscoveryResultFilter.filteredResults(results(start: 8), request: request),
                lastUpdated: Date(timeIntervalSince1970: 1_700_000_000))
        ], usedStaleCache: false)
    }

    private static func results(start: Int) -> [TMDbMovieResult] {
        (start..<(start + 8)).map { offset in
            TMDbMovieResult(id: 910_010 + offset,
                title: offset == 0
                    ? "Ein außergewöhnlich langer Filmtitel über eine gemeinsame Reise durch New York und die Rückkehr nach Hause"
                    : "Lokaler Entdecken-Film \(offset)",
                release_date: "2026-01-01", vote_average: 7.4,
                poster_path: AppShellUITestConfiguration.clubArtworkScenario == "browsing"
                    ? "/browsing-discovery-\(offset).png" : nil)
        }
    }
}
#endif
