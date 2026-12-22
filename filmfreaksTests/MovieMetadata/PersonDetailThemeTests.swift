#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct PersonDetailThemeTests {
    @Test func collectionKeepsPersonAndPortraitWhenOnlyTheSurfaceChanges() async throws {
        try await checkSheet(TMDbPersonDetailSheet(
            personId: 503, fallbackName: "Lokale Testperson", roleOrCharacter: "Regie"
        ), failPortrait: false)
    }

    @Test func searchKeepsFailedPortraitAndPersonWithoutAutomaticRetry() async throws {
        try await checkSheet(SRTMDbPersonDetailSheet(
            personId: 503, fallbackName: "Lokale Testperson", roleOrCharacter: "Die Archivarin"
        ), failPortrait: true)
    }

    private func checkSheet<Sheet: View>(_ sheet: Sheet, failPortrait: Bool) async throws {
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let probe = AppearanceHostProbe()
        let local = LocalPersonDetailSource()
        let images = CachedImageClient(load: { url, _ in
            try await local.image(url, fail: failPortrait)
        }, observe: { _, state in
            local.lastState = state
        })
        let window = try probe.mount(sheet
            .background { AppearanceHostedPage(sink: probe).hidden() }
            .environment(\.personSheetTestClient, PersonSheetTestClient(load: { id in
                local.load(id)
            }))
            .environment(\.cachedImageClient, images)
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark))
        defer { probe.close(window) }
        let terminal: CachedImageState = failPortrait ? .failure : .success
        try await dataSafetyEventually("Die Person und das lokale Porträt müssen aufgelöst sein.") {
            probe.sample?.canvas == [27, 11, 20] && local.lastState == terminal
        }
        let before = try #require(probe.sample)
        display.surfaceStyle = .driveIn
        try await dataSafetyEventually("Der Farbwechsel muss am bestehenden Host ankommen.") {
            probe.sample?.canvas == [9, 22, 50]
        }
        window.layoutIfNeeded()
        #expect(probe.sample?.identity == before.identity)
        #expect(local.people == [503])
        #expect(local.paths == ["lokal.png"])
        #expect(local.lastState == terminal)
    }

    @Test func narrowIdentityAndFullBiographyFitWithoutAPortrait() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing && runtime.requiresIsolation && !runtime.allowsLiveServices)
        let display = DisplaySettings.transient()
        let person = LocalPersonDetailSource().load(503, portrait: nil)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for large in [false, true] {
                let content = VStack(alignment: .leading) {
                    PersonDetailContent(isLoading: false, error: nil, details: person,
                        fallbackName: "", role: "Regie und Darstellerin in einer weiteren Rolle", expansion: nil)
                    PersonDetailContent(isLoading: false, error: "Fehler beim Laden der Personendaten.",
                        details: nil, fallbackName: "", role: nil, expansion: nil)
                }
                .padding()
                .modifier(MovieDetailAppearance())
                .environmentObject(display)
                .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
                .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                    reduceMotion: large, reduceTransparency: large, increasedContrast: large
                ))
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in
                    Issue.record("Ein fehlender Porträtpfad darf keinen Bildabruf starten.")
                    throw URLError(.notConnectedToInternet)
                }))
                let host = UIHostingController(rootView: content)
                let size = host.sizeThatFits(in: CGSize(width: 320, height: 20_000))
                #expect(size.width > 0 && size.width <= 321)
                #expect(size.height > 100 && size.height < 20_000)
            }
        }
    }
}

@MainActor
private final class LocalPersonDetailSource {
    var people: [Int] = []
    var paths: [String] = []
    var lastState: CachedImageState?

    func load(_ id: Int, portrait: String? = "/lokal.png") -> TMDbPersonDetails {
        people.append(id)
        return TMDbPersonDetails(id: id, name: "Lokale Testperson mit einem sehr langen Namen",
            biography: "Eine ausführliche Biografie für die Prüfung der Darstellung mit großer Schrift.",
            birthday: "1970-04-04", deathday: nil, place_of_birth: "Ein ungewöhnlich langer Ortsname am See",
            profile_path: portrait, homepage: nil, known_for_department: "Regie",
            also_known_as: ["Ein weiterer langer Name", "Lokaler Alias"], popularity: 12.5)
    }

    func image(_ url: URL, fail: Bool) throws -> CachedImageResult {
        paths.append(url.lastPathComponent)
        if fail { throw URLError(.notConnectedToInternet) }
        return .data(ImageArtworkTestSupport.png)
    }
}
#endif
