#if DEBUG
import Foundation

/// Only created by the opt-in isolated search theme fixture. Count entries into
/// the local clients, including retries, instead of counting button events.
@MainActor
final class AppShellUITestSearchTrace {
    private(set) var pages: [Int] = []
    private(set) var shelfRequests: [MovieDiscoveryShelfKind: Int] = [:]
    private var interrupted = false

    func record(_ kinds: [MovieDiscoveryShelfKind]) {
        for kind in kinds { shelfRequests[kind, default: 0] += 1 }
    }

    func reply(to query: String, page: Int) throws -> TMDbSearchResponse {
        pages.append(page)
        if query == "Leer" {
            return TMDbSearchResponse(page: page, results: [], total_pages: 1, total_results: 0)
        }
        if query == "Versuch", !interrupted {
            interrupted = true
            throw URLError(.notConnectedToInternet)
        }
        return AppShellUITestDiscoveryData.search(page: page)
    }
}
#endif
