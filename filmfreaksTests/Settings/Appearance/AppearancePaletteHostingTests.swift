#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct AppearancePaletteHostingTests {
    @Test func oneHostFollowsEffectiveSchemeAndAccessibilityOverrides() async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        let window = UIWindow(windowScene: scene)
        let settings = DisplaySettings.transient()
        let sink = PaletteObservation()
        let initial = MovieDetailAccessibilitySettings(reduceMotion: false, reduceTransparency: false)
        let adapted = MovieDetailAccessibilitySettings(
            reduceMotion: true, reduceTransparency: true, increasedContrast: true
        )
        @MainActor
        func page(_ scheme: ColorScheme, _ access: MovieDetailAccessibilitySettings) -> AnyView {
            AnyView(
                PaletteProbe(sink: sink)
                    .environmentObject(settings)
                    .environment(\.colorScheme, scheme)
                    .environment(\.movieDetailAccessibilityOverride, access)
            )
        }

        let host = UIHostingController(rootView: page(.dark, initial))
        window.rootViewController = host
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        for (scheme, access) in [(ColorScheme.dark, initial), (.light, adapted), (.dark, initial)] {
            host.rootView = page(scheme, access)
            let expected = PaletteObservation.Value(
                bordeaux: scheme == .dark ? [27, 11, 20] : [255, 244, 236],
                cobalt: scheme == .light ? [255, 243, 214] : [9, 22, 50],
                motion: !access.reduceMotion, material: !access.reduceTransparency,
                strongOutline: access.increasedContrast
            )
            try await dataSafetyEventually("Die gehosteten Farben müssen der lokalen Umgebung folgen.") {
                sink.latest == expected && host.viewIfLoaded?.window === window
            }
        }
        #expect(settings.colorScheme == .system)
        #expect(settings.defaults == nil)
    }
}

@MainActor
private final class PaletteObservation {
    struct Value: Equatable {
        let bordeaux: [Int]
        let cobalt: [Int]
        let motion: Bool
        let material: Bool
        let strongOutline: Bool
    }

    var latest: Value?
}

@MainActor
private struct PaletteProbe: View {
    @EnvironmentObject private var settings: DisplaySettings
    @Environment(\.self) private var environment
    private var reader = AppearancePaletteReader()
    private let sink: PaletteObservation

    init(sink: PaletteObservation) {
        self.sink = sink
    }

    var body: some View {
        let red = reader.palette(for: .redCarpet, settings: settings)
        let blue = reader.palette(for: .driveIn, settings: settings)
        let standard = reader.palette(for: .standard, settings: settings)
        let value = PaletteObservation.Value(
            bordeaux: AppearanceColorProbe(red.canvas, in: environment).bytes,
            cobalt: AppearanceColorProbe(blue.canvas, in: environment).bytes,
            motion: red.allowsMotion, material: standard.usesSystemMaterial,
            strongOutline: blue.controlOutline == blue.text
        )
        HStack {
            red.canvas
            blue.canvas
            Rectangle().fill(standard.cardSurface(.thinMaterial, standardFallback: standard.card))
        }
        .onChange(of: value, initial: true) { _, resolved in sink.latest = resolved }
    }
}
#endif
