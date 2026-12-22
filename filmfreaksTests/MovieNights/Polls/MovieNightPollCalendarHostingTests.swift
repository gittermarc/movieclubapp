#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightPollCalendarHostingTests {
    @Test func narrowPhoneShowsFullMonthAndRegularPhoneFitsGridInEveryPreset() throws {
        let display = try isolatedDisplay()
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            let host = UIHostingController(rootView: calendar(display, large: false))
            check(host, width: 320, list: true)
            check(host, width: 390, list: false)
        }
        #expect(display.defaults == nil)
    }

    @Test func correctionStaysWithinVariableWindowAtRegularAndMaximumTextSizes() throws {
        let display = try isolatedDisplay()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for large in [false, true] {
                let host = UIHostingController(rootView: calendar(display, large: large, correction: true))
                let plain = UIHostingController(rootView: calendar(display, large: large))
                for width in [CGFloat(768), 540, 320, 390, 375] {
                    let before = plain.sizeThatFits(in: CGSize(width: width, height: 100_000))
                    let after = check(host, width: width, list: large || width == 320)
                    // The text and its correction action must occupy real space.
                    #expect(after.height >= before.height + 44,
                        "Preset \(preset), AX5 \(large), Breite \(width), vorher \(before.height), mit Hinweis \(after.height)")
                }
            }
        }
    }

    private func isolatedDisplay() throws -> DisplaySettings {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return DisplaySettings.transient()
    }

    private func calendar(_ display: DisplaySettings, large: Bool, correction: Bool = false) -> some View {
        let today = MovieNightPollDay(year: 2027, month: 3, day: 8)
        let second = MovieNightPollDay(year: 2027, month: 3, day: 15)
        let gap = MovieNightPollDay(year: 2027, month: 3, day: 28)
        let month = Binding<MovieNightPollDay>(get: { today }, set: { _ in
            Issue.record("Eine Layoutänderung darf den Monat nicht wechseln.")
        })
        let access = MovieDetailAccessibilitySettings(reduceMotion: true,
            reduceTransparency: large, increasedContrast: large)
        let message = "02:30 Uhr. Diese Uhrzeit gibt es an diesem Tag nicht. Wähle eine andere Uhrzeit."
        return MovieNightPollCalendarView(month: month, today: today, counts: [today: 1, second: 2],
            issueDay: correction ? gap : nil, issue: correction ? message : nil,
            onDay: { _ in Issue.record("Das Layout darf die Tagesauswahl nicht ändern.") },
            onCorrect: { _ in Issue.record("Das Layout darf keine Zeitwahl öffnen.") })
            .padding(.horizontal, 16)
            .movieNightPage(display)
            .environmentObject(display)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.movieDetailAccessibilityOverride, access)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            .dynamicTypeSize(large ? .accessibility5 : .large)
            .fontDesign(display.preferredFontDesign)
    }

    @discardableResult
    private func check<Content: View>(_ host: UIHostingController<Content>, width: CGFloat, list: Bool) -> CGSize {
        let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
        #expect(size.height.isFinite && size.height >= 6 * 44 && size.height < 100_000)
        if list {
            #expect(size.height >= 31 * 44)
        } else {
            #expect(size.height < 31 * 44, "Raster bei \(width) pt, gemessene Höhe \(size.height) pt")
        }
        return size
    }
}
#endif
