internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct AppearanceActionTests {
    @Test func primarySecondaryLoadingAndSwipeUseReadablePairs() throws {
        let display = DisplaySettings.transient()
        for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
            display.surfaceStyle = style
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high)
                    let palette = context.resolve(display.surfaceStyle, display)
                    try verifyActions(palette, in: context)
                    for choice in DisplaySettings.AccentColorPreference.allCases {
                        display.accentColor = choice
                        let manual = context.resolve(style, display, accent: .currentSetting)
                        try verifyActions(manual, in: context)
                        #expect(display.accentColor == choice)
                    }
                }
            }
        }
    }

    private func verifyActions(_ palette: AppearancePalette, in context: AppearanceTestContext) throws {
        for kind in [AppearanceActionKind.primary, .secondary] {
            for enabled in [true, false] {
                let pair = try #require(palette.actionColors(kind, enabled: enabled))
                let fill = context.sample(pair.fill)
                let ink = context.sample(pair.foreground)
                #expect(fill.opacity == 1)
                #expect(ink.opacity == 1)
                #expect(ink.ratio(over: fill) >= 4.5)
                if enabled && kind == .primary {
                    #expect(pair.fill == palette.primaryAction?.fill)
                    #expect(pair.foreground == palette.primaryAction?.foreground)
                } else {
                    #expect(context.sample(palette.controlOutline).ratio(over: fill) >= 3)
                }
            }
            #expect(palette.actionColors(kind, enabled: true, role: .destructive) == nil)
            #expect(palette.actionColors(kind, enabled: true, role: .cancel) == nil)
        }
        let swipe = context.sample(palette.swipeTint(in: context.environment))
        #expect(context.sample(.white).ratio(over: swipe) >= 4.5)
    }

    @Test func standardDefersToExistingControlsAndSurfaceFallbacks() {
        let display = DisplaySettings.transient()
        let context = AppearanceTestContext(.dark)
        let legacy = AppearanceColorPair(fill: .red, foreground: .black)
        for preset in [DisplaySettings.AppearancePreset.blockbuster, .filmNoir, .festivalCut, .neonNight] {
            display.applyPreset(preset)
            let palette = context.resolve(display.surfaceStyle, display)
            #expect(palette.actionColors(.primary, enabled: true) == nil)
            #expect(palette.actionColors(.secondary, enabled: false) == nil)
            #expect(palette.swipeTint(in: context.environment) == Color.accentColor)
            #expect(palette.canvasColor(standard: .red) == Color.red)
            #expect(palette.cardColor(standard: .green) == Color.green)
            #expect(palette.textColor(standard: .blue) == Color.blue)
            #expect(palette.selectionColors(standard: legacy).fill == legacy.fill)
        }
        for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
            let palette = context.resolve(style, display)
            #expect(palette.canvasColor(standard: .red) == palette.canvas)
            #expect(palette.cardColor(standard: .green) == palette.card)
            #expect(palette.textColor(standard: .blue) == palette.text)
            #expect(palette.textColor(standard: .blue, isMetadata: true) == palette.metadata)
            #expect(palette.selectionColors(standard: legacy).foreground == palette.selection.foreground)
        }
    }
}
