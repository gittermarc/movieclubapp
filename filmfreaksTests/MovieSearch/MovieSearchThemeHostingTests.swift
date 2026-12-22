#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieSearchThemeHostingTests {
    @Test func localSearchAndRootResolveTheSameSettingsWithoutRemounting() async throws {
        let local = AppearanceHostProbe()
        let tab = AppearanceHostProbe()
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let localWindow = try local.mount(AppearanceHostedPage(sink: local)
            .modifier(MovieSearchAppearance())
            .environmentObject(display)
            .environment(\.colorScheme, .dark))
        defer { local.close(localWindow) }
        let tabWindow = try tab.mount(AppearanceHostedPage(sink: tab)
            .modifier(MovieSearchAppearance())
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark))
        defer { tab.close(tabWindow) }
        try await dataSafetyEventually("Beide Suchansichten müssen dieselbe Bordeauxfläche lesen.") {
            local.sample?.canvas == [27, 11, 20] && tab.sample?.canvas == local.sample?.canvas
        }
        let first = try #require(local.sample)
        let second = try #require(tab.sample)
        #expect(first.hasRoot && second.hasRoot)
        #expect(first.owner == ObjectIdentifier(display) && second.owner == first.owner)
        display.applyPreset(.driveIn)
        try await dataSafetyEventually("Die effektive dunkle Umgebung muss Kobalt zeigen.") {
            local.sample?.canvas == [9, 22, 50] && tab.sample?.canvas == local.sample?.canvas
        }
        #expect(local.sample?.identity == first.identity && tab.sample?.identity == second.identity)
        #expect(local.sample?.accent == tab.sample?.accent)
    }

    @Test func shelfReasonsAndFeedbackTargetsRemainReachable() async throws {
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            for width in [320, 768] {
                let matrix = try RecommendationLayout.matrix(width)
                let layout = try #require(matrix.first {
                    $0.adapted == (preset == .redCarpet) && $0.size.isAccessibilitySize == (width == 320)
                })
                layout.display.applyPreset(preset)
                try await layout.checkDiscovery()
                try await layout.checkFeedback()
            }
        }
    }

    @Test func resultsWithoutArtworkAndOfflineRetryFitBothSurfaces() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing && runtime.requiresIsolation && !runtime.allowsLiveServices)
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for width in [CGFloat(320), 768] {
                let large = width == 320
                let result = TMDbMovieResult(id: 702, title: "Ein sehr langer Filmtitel ganz ohne Plakat",
                    release_date: "2026-04-04", vote_average: 6.5, poster_path: nil, genre_ids: [28])
                let content = VStack(alignment: .leading) {
                    MovieSearchResultCardView(result: result, isInWatched: false, isInBacklog: true,
                        onOpenDetail: {}, onAddToWatched: {}, onAddToBacklog: {})
                    MovieSearchFailureView(message: "Du bist offline. Prüfe deine Internetverbindung.", retry: {})
                    MovieSearchToastView(message: "Der Film wurde zum Backlog hinzugefügt.")
                }
                .padding(.horizontal, 16)
                .modifier(MovieSearchAppearance())
                .environmentObject(display)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
                .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                    reduceMotion: large, reduceTransparency: large, increasedContrast: large))
                .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in
                    throw URLError(.notConnectedToInternet)
                }))
                let host = UIHostingController(rootView: content)
                let measured = host.sizeThatFits(in: CGSize(width: width, height: 20_000))
                #expect(measured.width > 0 && measured.width <= width + 1)
                #expect(measured.height >= 132 && measured.height < 20_000)
            }
        }
    }
}
#endif
