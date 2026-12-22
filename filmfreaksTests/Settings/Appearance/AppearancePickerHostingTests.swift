#if DEBUG && targetEnvironment(simulator)
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct AppearancePickerHostingTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func eachCardUsesItsOwnSchemeLabelsAndContrastingSelection() {
        let display = DisplaySettings.transient()
        display.applyPreset(.driveIn)
        #expect(Preset.redCarpet.appearanceTags == ["Dunkel", "Cozy", "Cards"])
        #expect(Preset.driveIn.appearanceTags == ["Hell", "Normal", "Plain"])
        let labels = Set(Preset.allCases.map { $0.appearanceLabel })
        #expect(labels.count == 6)
        for preset in Preset.allCases {
            let config = preset.configuration
            let tags = [config.colorScheme.label, config.uiDensity.label, config.cardStyle.label]
            #expect(preset.appearanceTags == tags)
            for part in [preset.title, preset.subtitle] + tags {
                #expect(preset.appearanceLabel.contains(part))
            }
            for host in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let ctx = AppearanceTestContext(config.colorScheme.resolved ?? host, high: high)
                    let style = AppearancePresetCardStyle(preset: preset, settings: display,
                                                          environment: ctx.environment, access: ctx.access)
                    let surface = ctx.sample(style.background)
                    let fill = ctx.sample(style.marker.fill)
                    #expect(ctx.sample(style.text).ratio(over: surface) >= 4.5)
                    #expect(ctx.sample(style.details).ratio(over: surface) >= 4.5)
                    #expect(ctx.sample(style.outline).ratio(over: surface) >= 3)
                    #expect(fill.ratio(over: surface) >= 3)
                    #expect(ctx.sample(style.marker.foreground).ratio(over: fill) >= 4.5)
                    if preset == .redCarpet { #expect(surface.matches(0x4B1629)) }
                    if preset == .driveIn { #expect(surface.matches(0xFFFCF3)) }
                }
            }
        }
        #expect(display.currentPreset == .driveIn)
    }

    @Test func smallAndWideCardsAndLivePreviewsGrowVerticallyWithText() throws {
        for preset in [Preset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            for viewport in [CGFloat(232), 644] {
                let width = AppearancePresetLayout.cardWidth(viewport: viewport, large: false)
                let large = AppearancePresetLayout.cardWidth(viewport: viewport, large: true)
                #expect(width >= 44 && width <= viewport - 10)
                #expect(large >= width && large <= viewport - 10)
                let card = AppearancePresetCard(preset: preset, isSelected: true, action: {})
                let base = try height(card, display, width: width, size: .large)
                let expanded = try height(card, display, width: large, size: .accessibility3)
                #expect(expanded > base)
                let preview = AppearancePreviewCard()
                let normal = try height(preview, display, width: viewport, size: .large)
                let bigger = try height(preview, display, width: viewport, size: .accessibility3)
                #expect(bigger > normal)
            }
            #expect(display.currentPreset == preset)
            #expect(display.defaults == nil)
        }
    }

    @Test func openPickerDoesNotOverrideTheRootOrRecreateItsSiblings() async throws {
        let display = DisplaySettings.transient()
        display.applyPreset(.driveIn)
        let probe = AppearanceHostProbe()
        let window = try probe.mount(PickerTestHost(display: display, probe: probe))
        defer { probe.close(window) }
        try await dataSafetyEventually("Die aktive Karte verwendet Kobalt auf Creme.") {
            probe.sample?.accent == [21, 63, 196] && probe.sample?.canvas == [255, 243, 214]
        }
        let first = try #require(probe.sample)
        display.applyPreset(.redCarpet)
        try await dataSafetyEventually("Red Carpet muss das wirksame Schema der Wurzel ändern.") {
            probe.sample?.accent == [255, 211, 131] && probe.sample?.canvas == [27, 11, 20]
        }
        display.colorScheme = .light
        try await dataSafetyEventually("Eine offene Vorschau behält die gewählte Fläche.") {
            probe.sample?.accent == [134, 29, 66] && probe.sample?.canvas == [255, 244, 236]
        }
        #expect(display.currentPreset == nil)
        #expect(display.surfaceStyle == .redCarpet)
        #expect(probe.sample?.identity == first.identity)
    }

    private func height<V: View>(_ view: V, _ display: DisplaySettings, width: CGFloat,
                                 size: DynamicTypeSize) throws -> CGFloat {
        let high = size.isAccessibilitySize
        let access = MovieDetailAccessibilitySettings(reduceMotion: high, reduceTransparency: high,
                                                       increasedContrast: high)
        let page = view.environmentObject(display)
            .environment(\.colorScheme, display.colorScheme.resolved ?? .light)
            .environment(\.movieDetailAccessibilityOverride, access)
            .dynamicTypeSize(size)
            .fixedSize(horizontal: false, vertical: true)
        return try measure(page, width: width)
    }

    private func measure<Page: View>(_ page: Page, width: CGFloat) throws -> CGFloat {
        let probe = AppearanceHostProbe()
        let window = try probe.mount(page)
        defer { probe.close(window) }
        let host = try #require(window.rootViewController as? UIHostingController<Page>)
        let result = host.sizeThatFits(in: CGSize(width: width, height: 10_000))
        #expect(result.width <= width + 1)
        #expect(result.height >= 44 && result.height < 10_000)
        return result.height
    }
}

/// A UIKit test window can keep its own style. Supply the effective scheme
/// explicitly so the test observes changes independently of simulator settings.
private struct PickerTestHost: View {
    @ObservedObject var display: DisplaySettings
    let probe: AppearanceHostProbe

    var body: some View {
        VStack {
            AppearancePresetPickerRow()
            AppearancePreviewCard()
            AppearanceHostedPage(sink: probe)
        }
        .movieClubAppearance(display)
        .environment(\.colorScheme, display.preferredColorScheme ?? .light)
    }
}
#endif
