#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

/// Count real starts in both dependency paths. A missing backdrop uses
/// the poster fallback, including when that poster cannot be decoded.
@MainActor
final class MovieDetailThemeTestClient {
    let backdrop: Bool
    var style: AppearanceSurfaceStyle?
    var identity: UUID?
    private(set) var details = 0
    private(set) var providers = 0
    private(set) var imageStarts: [URL] = []
    private(set) var loading: [CachedImageRequest] = []
    private(set) var completed: [CachedImageRequest] = []
    private(set) var imageStates: [CachedImageState] = []

    init(backdrop: Bool) { self.backdrop = backdrop }

    func coordinator() -> MovieMetadataLoadCoordinator {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { [self] id in await film(id) },
            fetchMovieWatchProviders: { [self] _, _ in
                await countProvider()
                return nil
            }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
    }

    private func film(_ id: Int) -> TMDbMovieDetails {
        details += 1
        return TMDbMovieDetails(id: id, title: "Lichtspiele", runtime: 111,
            vote_average: 7, poster_path: "/local-poster.png",
            backdrop_path: backdrop ? "/local-scene.png" : nil)
    }

    private func countProvider() { providers += 1 }

    var images: CachedImageClient {
        CachedImageClient(load: { [self] url, _ in
            try await image(url)
        }, observe: { [self] request, state in
            if state == .loading { loading.append(request) }
            if state == .success || state == .failure {
                completed.append(request)
                imageStates.append(state)
            }
        })
    }

    private func image(_ url: URL) throws -> CachedImageResult {
        imageStarts.append(url)
        guard backdrop else { throw URLError(.cannotDecodeContentData) }
        return .data(ImageArtworkTestSupport.png)
    }

    var poster: URL? {
        MovieMetadataPresentation.posterURL(path: "/local-poster.png", width: .w500)
    }

    var fallback: URL? {
        MovieMetadataPresentation.posterURL(path: "/local-poster.png", width: .w342)
    }

    var scene: URL? {
        MovieMetadataPresentation.backdropURL(path: "/local-scene.png", width: .w1280)
    }

    /// Let tasks triggered by the new layout run before comparing their counters.
    /// Keep the original baseline even if a late extra request has already finished.
    func waitForSurface(_ expected: AppearanceSurfaceStyle, in host: SettledHostingWindow,
                        label: String) async throws {
        var consecutive = 0
        try await dataSafetyEventually("\(label) TMC_DETAIL:style TMC_DETAIL:\(expected.rawValue)") {
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            if self.style == expected && host.view.window === host.window {
                consecutive += 1
            } else {
                consecutive = 0
            }
            return consecutive >= 2
        }
    }

    /// The fallback and the foreground poster have the same last path component.
    /// A fast response from the former must never stand in for the latter.
    func waitForImage(_ url: URL?, label: String) async throws {
        let expected = try #require(url)
        let key = CachedImageRequest(url: expected, target: nil, scale: 1, identity: nil)
        try await dataSafetyEventually("\(label) TMC_DETAIL:imageStart") {
            self.loading.contains(key) && self.imageStarts.contains(expected)
        }
        try await dataSafetyEventually("\(label) TMC_DETAIL:completion") {
            self.completed.contains(key)
        }
        let index = try #require(completed.lastIndex(of: key))
        let terminal: CachedImageState = backdrop ? .success : .failure
        #expect(imageStates[index] == terminal, "\(label) TMC_DETAIL:imageState")
    }
}

struct MovieDetailThemeTestMarker: View {
    @MovieDetailTheme private var theme
    @State private var identity = UUID()
    let client: MovieDetailThemeTestClient

    var body: some View {
        Color.clear
            .onChange(of: theme.palette?.style, initial: true) { _, style in
                client.identity = identity
                client.style = style
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
#endif
