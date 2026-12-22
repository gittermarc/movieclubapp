#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

extension MovieDetailThemeHostingTests {
    @Test func backgroundLoadsFromEmptyAndPrefersBackdropToPoster() async throws {
        let client = MovieDetailThemeTestClient(backdrop: true)
        let url = try #require(client.scene)
        try await checkBackground(client, backdrop: url, fallback: client.fallback,
                                  expected: url, label: "TMC_DETAIL:backdrop")
    }

    @Test func backgroundKeepsFailedFallbackSeparateFromForegroundPoster() async throws {
        let client = MovieDetailThemeTestClient(backdrop: false)
        let url = try #require(client.fallback)
        let poster = try #require(client.poster)
        #expect(url != poster && url.lastPathComponent == poster.lastPathComponent)
        try await checkBackground(client, backdrop: nil, fallback: url,
                                  expected: url, label: "TMC_DETAIL:fallback")
        #expect(!client.completed.contains { $0.url == poster })
    }

    @Test func backgroundWithNoArtworkDoesNotStartAnImageRequest() async throws {
        let client = MovieDetailThemeTestClient(backdrop: false)
        try await checkBackground(client, backdrop: nil, fallback: nil,
                                  expected: nil, label: "TMC_DETAIL:noBackdrop")
    }

    /// Probe the real background on its own. No foreground poster, repository
    /// or metadata transition can satisfy this check on behalf of the image.
    private func checkBackground(_ client: MovieDetailThemeTestClient, backdrop: URL?,
                                 fallback: URL?, expected: URL?, label: String) async throws {
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let page = MovieMetadataHeroBackgroundView(
            backdropURL: backdrop, fallbackURL: fallback, reduceTransparency: false
        )
        .frame(width: 320, height: 190)
        .overlay { MovieDetailThemeTestMarker(client: client) }
        .environment(\.cachedImageClient, client.images)
        .movieClubAppearance(display)
        let host = try SettledHostingWindow(rootView: page)
        defer { host.close() }
        try await host.show()
        try await client.waitForSurface(.redCarpet, in: host, label: label)
        if let expected {
            try await client.waitForImage(expected, label: label)
        }
        let urls = expected.map { [$0] } ?? []
        #expect(client.imageStarts == urls, "\(label) TMC_DETAIL:imageStart")
        let requests = client.completed
        display.surfaceStyle = .driveIn
        try await client.waitForSurface(.driveIn, in: host, label: label)
        #expect(client.imageStarts == urls, "\(label) TMC_DETAIL:reload")
        #expect(client.completed == requests, "\(label) TMC_DETAIL:completion")
        #expect(host.appearances == 1 && host.departures == 0, "\(label) TMC_DETAIL:appearance")
    }
}
#endif
