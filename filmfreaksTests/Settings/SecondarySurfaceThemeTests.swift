#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct SecondarySurfaceThemeTests {
    private let presets: [DisplaySettings.AppearancePreset] = [.blockbuster, .redCarpet, .driveIn]

    @Test func quickStartMeasuresItsLongestPageAtTheOfferedWidth() {
        for preset in presets {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let pager = QuickStartPager(page: .constant(1))
            let normal = measure(pager, display: display, size: .large)
            let largest = measure(pager, display: display, size: .accessibility5)
            #expect(normal.width <= 289 && normal.height > 100)
            #expect(largest.width <= 289 && largest.height.isFinite)
            #expect(largest.height > normal.height)
        }
    }

    @Test func eachToastStyleKeepsItsOwnIdentityAndRoomForTheMessage() {
        let group = RatingQualityLayoutSupport.longName
        let message = "Die Sammlung der Gruppe \(group) steht auf diesem Gerät zur Verfügung."
        for preset in presets {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            for style in [ToastStyle.progress, .success, .error, .info] {
                let toast = Toast(style: style, title: "Gruppenstatus", message: message)
                let compact = Toast(style: style, title: toast.title, message: nil)
                let height = measure(AppToastBanner(toast: compact, onDismiss: {}),
                                     display: display, size: .accessibility5).height
                let banner = AppToastBanner(toast: toast) { Issue.record("Unerwartetes Schließen") }
                let long = measure(banner, display: display, size: .accessibility5)
                #expect(long.height > height && long.height.isFinite && long.width <= 289)
                #expect(banner.toast.id == toast.id && banner.toast.style == style)
            }
        }
    }

    @Test func changingTheOpenFormSurfaceDoesNotAddAMovie() async throws {
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let probe = AppearanceHostProbe()
        let form = AddMovieView { _ in Issue.record("Die Farbwahl darf keinen Film anlegen.") }
            .background { AppearanceHostedPage(sink: probe).hidden() }
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: form, viewport: CGSize(width: 320, height: 640))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("Die manuelle Eingabe erhält die Bordeauxfläche.") {
            probe.sample?.canvas == [27, 11, 20]
        }
        let original = try #require(probe.sample)
        display.surfaceStyle = .driveIn
        try await dataSafetyEventually("Die manuelle Eingabe folgt dem tatsächlich dunklen Schema.") {
            probe.sample?.canvas == [9, 22, 50]
        }
        #expect(probe.sample?.identity == original.identity)
        #expect(host.appearances == 1 && host.departures == 0)
    }

    private func measure<Content: View>(_ content: Content, display: DisplaySettings, size: DynamicTypeSize) -> CGSize {
        let page = content.modifier(MovieDetailAppearance())
            .environmentObject(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            .environment(\.dynamicTypeSize, size)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
        return UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: 288, height: 20_000))
    }
}
#endif
