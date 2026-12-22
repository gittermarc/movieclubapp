internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct AppearanceAccentTests {
    private typealias Accent = DisplaySettings.AccentColorPreference
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func presetAccentsKeepTheOriginalColorsAndBothNewIdentifiers() {
        let actual = Preset.allCases.map { $0.configuration.accentColor }
        let expected: [Accent] = [.orange, .gray, .teal, .cyan, .champagne, .cobalt]
        #expect(actual == expected)
        #expect(Accent.champagne.rawValue == "champagne" && Accent.champagne.label == "Champagner")
        #expect(Accent.cobalt.rawValue == "cobalt" && Accent.cobalt.label == "Kobalt")
        #expect(Accent.yellow.color == Color.yellow && Accent.yellow.designStyle == nil)
        #expect(Accent.blue.color == Color.blue && Accent.blue.designStyle == nil)
        for accent in Accent.allCases where accent != .champagne && accent != .cobalt {
            #expect(accent.designStyle == nil)
        }
    }

    @Test func adaptiveTintsAndExactDesignPairsSurviveBothContrastModes() throws {
        let cases: [(Preset, ColorScheme, UInt32, UInt32)] = [
            (.redCarpet, .dark, 0xFFD383, 0x1B0B14), (.redCarpet, .light, 0x861D42, 0xFFFFFF),
            (.driveIn, .light, 0x153FC4, 0xFFFFFF), (.driveIn, .dark, 0xA4C1FF, 0x091632)
        ]
        let display = DisplaySettings.transient()
        for (preset, scheme, fill, ink) in cases {
            display.applyPreset(preset)
            for high in [false, true] {
                let context = AppearanceTestContext(scheme, high: high)
                let swatch = display.accentColor.swatch(in: context.environment)
                #expect(context.sample(display.tintColor).matches(fill))
                #expect(context.sample(swatch.fill).matches(fill))
                #expect(context.sample(swatch.foreground).matches(ink))
                let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                let action = try #require(palette.primaryAction)
                #expect(context.sample(palette.accent).matches(fill))
                #expect(context.sample(action.fill).matches(fill))
                #expect(context.sample(action.foreground).matches(ink))
                #expect(display.currentPreset == preset)
            }
        }
    }

    @Test func manualAccentWorksOnSystemAndOppositeThemedSurfaces() throws {
        let display = DisplaySettings.transient()
        for choice in [Accent.champagne, .cobalt] {
            display.accentColor = choice
            let opposite: AppearanceSurfaceStyle = choice == .champagne ? .driveIn : .redCarpet
            for style in [AppearanceSurfaceStyle.standard, opposite] {
                display.surfaceStyle = style
                for scheme in [ColorScheme.light, .dark] {
                    for high in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high)
                        let palette = context.resolve(style, display, accent: .currentSetting)
                        let primary = try #require(palette.actionColors(.primary, enabled: true))
                        let secondary = try #require(palette.actionColors(.secondary, enabled: true))
                        let disabled = try #require(palette.actionColors(.primary, enabled: false))
                        for pair in [primary, secondary, disabled, palette.selection] {
                            let ratio = context.sample(pair.foreground).ratio(over: context.sample(pair.fill))
                            #expect(ratio >= 4.5, "\(choice) · \(style) · \(scheme) · \(ratio)")
                        }
                        let swipe = palette.swipeTint(in: context.environment)
                        #expect(context.sample(.white).ratio(over: context.sample(swipe)) >= 4.5)
                        let swatch = choice.swatch(in: context.environment)
                        if style == .standard {
                            #expect(primary.fill == swatch.fill)
                            #expect(primary.foreground == swatch.foreground)
                            #expect(palette.actionColors(.primary, enabled: true, role: .destructive) == nil)
                        } else {
                            let ink = context.sample(palette.accent)
                            let limit = high ? 6.99 : 4.64
                            #expect(ink.ratio(over: context.sample(palette.softAccent)) >= limit)
                            #expect(primary.fill == palette.accent)
                            if !high {
                                #expect(ink.bytes == context.sample(swatch.fill).bytes)
                            }
                        }
                        #expect(display.accentColor == choice && display.surfaceStyle == style)
                    }
                }
            }
        }
    }

    @Test func everyOpaquePickerSwatchCarriesALegibleCheckmark() {
        for scheme in [ColorScheme.light, .dark] {
            let context = AppearanceTestContext(scheme)
            for choice in Accent.allCases {
                let pair = choice.swatch(in: context.environment)
                let fill = context.sample(pair.fill)
                let mark = context.sample(pair.foreground)
                #expect(fill.opacity == 1 && mark.opacity == 1)
                #expect(mark.ratio(over: fill) >= 4.5, "\(choice) · \(scheme)")
            }
        }
    }
}
