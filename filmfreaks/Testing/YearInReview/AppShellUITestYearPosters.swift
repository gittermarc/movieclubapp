#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation
internal import SwiftUI

/// Bound to this one isolated shell. The optional button reaches a renderer,
/// never a transport. The original history and unflagged launches stay unchanged.
@MainActor
final class AppShellUITestYearPosters: ObservableObject {
    private typealias Poster = ShellYearPoster
    private enum Mode: Equatable { case local, missing }
    private let mode: Mode
    let response: AppShellUITestYearPosterResponse?
    let portraits: AppShellUITestYearPortraits?
    let cover: AppShellUITestYearCover?
    @Published private(set) var reads = 0
    @Published private(set) var requests = 0

    private static var selected: Mode? {
        guard AppShellUITestConfiguration.usesYearInReview else { return nil }
        let flags = ProcessInfo.processInfo.arguments
        let local = flags.contains("-shell-ui-year-posters")
        let missing = flags.contains("-shell-ui-year-missing")
        guard local != missing else { return nil }
        return local ? .local : .missing
    }

    init?() {
        guard let selected = Self.selected else { return nil }
        mode = selected
        portraits = AppShellUITestYearPortraits(local: selected == .local)
        cover = AppShellUITestYearCover()
        response = selected == .missing && AppShellUITestYearClubData.holdResponse
            ? AppShellUITestYearPosterResponse() : nil
    }

    private static func poster(for id: UUID) -> Poster? {
        if AppShellUITestYearClubData.usesBridgeArtwork(id) { return .bridge }
        return Poster.allCases.first { AppShellUITestYearInReview.id($0.rawValue) == id }
    }

    static func addPaths(to history: [Movie]) -> [Movie] {
        guard selected != nil else { return history }
        return history.map { film in
            guard let motif = poster(for: film.id) else { return film }
            var copy = film
            copy.posterPath = motif.path
            return copy
        }
    }

    lazy var client = YearInReviewImageClient(
        load: { [weak self] evidence, spec in
            try Task.checkCancellation()
            if case .portrait(let id) = spec.kind {
                guard let portrait = await self?.portraits?.read(evidence, id: id) else { return nil }
                return try await portrait.render(spec.target)
            }
            guard spec.kind == .poster, let motif = await self?.read(evidence, target: spec.target) else { return nil }
            let pixels = try await motif.render(spec.target)
            // Return the prepared bitmap even after cancellation to exercise
            // the actual preview owner's rejection of a stale response.
            await self?.cover?.holdIfRequested(motif, target: spec.target)
            return pixels
        },
        posterLoader: { [weak self] url, target in
            try Task.checkCancellation()
            if let portrait = await self?.portraits?.request(url) {
                return try await portrait.render(target)
            }
            guard let motif = await self?.request(url) else { throw URLError(.badURL) }
            let pixels = try await motif.render(target)
            await self?.response?.holdFirst()
            return pixels
        },
        personLoader: portraits?.loader
    )

    private func read(_ evidence: YearInReviewImageEvidence, target: ImagePixelSize) -> Poster? {
        guard Self.selected == mode else { return nil }
        reads += 1
        cover?.record(evidence, target: target)
        guard mode == .local, let motif = Self.poster(for: evidence.filmID),
              evidence.posterPath == motif.path else { return nil }
        return motif
    }

    private func request(_ url: URL) -> Poster? {
        guard Self.selected == mode else { return nil }
        requests += 1
        guard mode == .missing, let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "https", parts.host == "image.tmdb.org",
              parts.query == nil, parts.fragment == nil else { return nil }
        return Poster.allCases.first { $0.path == "/" + url.lastPathComponent }
    }
}

/// Count both stages independently. No names or paths enter the fixture status.
struct AppShellUITestYearPosterProbe: View {
    @ObservedObject var source: AppShellUITestYearPosters

    var body: some View {
        Text(verbatim: String(source.reads))
            .accessibilityIdentifier("shell.fixture.year.posterReads")
        Text(verbatim: String(source.requests))
            .accessibilityIdentifier("shell.fixture.year.posterRequests")
        if let portraits = source.portraits { AppShellUITestYearPortraitProbe(source: portraits) }
    }
}
#endif
