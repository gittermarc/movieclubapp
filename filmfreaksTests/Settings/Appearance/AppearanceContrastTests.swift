internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct AppearanceContrastTests {
    @Test func solidSurfacesAndCompositedSeparatorsMeetTheirRoleThresholds() throws {
        let settings = DisplaySettings.transient()
        for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(style, settings)
                        let separator = context.sample(palette.separator)
                        if high || opaque {
                            #expect(separator.opacity == 1)
                        } else {
                            #expect(separator.opacity > 0 && separator.opacity < 1)
                        }
                        try check(palette, in: context, label: "\(style) · \(scheme) · high=\(high)")
                    }
                }
            }
        }
    }

    @Test func allManualAccentPreferencesRemainReadableWithoutChangingTheChoice() throws {
        let settings = DisplaySettings.transient()
        for choice in DisplaySettings.AccentColorPreference.allCases {
            settings.accentColor = choice
            for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
                for scheme in [ColorScheme.light, .dark] {
                    for high in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high)
                        let palette = context.resolve(style, settings, accent: .currentSetting)
                        let label = "\(choice) · \(style) · \(scheme) · high=\(high)"
                        let design = choice.designStyle == style
                        let minimum = design ? 4.5 : (high ? 6.99 : 4.64)
                        try check(palette, in: context, label: label, accentMinimum: minimum)
                        if design {
                            #expect(palette.accent == context.resolve(style, settings).accent)
                        }
                        #expect(settings.accentColor == choice)
                        let standard = context.resolve(.standard, settings)
                        if choice.designStyle == nil {
                            #expect(standard.accent == settings.tintColor)
                        } else {
                            #expect(standard.accent == choice.swatch(in: context.environment).fill)
                        }
                    }
                }
            }
        }
    }

    @Test func primaryButtonsHaveTheExpectedContrastAndWhiteOnGoldWouldFail() throws {
        let settings = DisplaySettings.transient()
        let dark = AppearanceTestContext(.dark)
        let light = AppearanceTestContext(.light)
        let gold = try #require(dark.resolve(.redCarpet, settings).primaryAction)
        let blue = try #require(light.resolve(.driveIn, settings).primaryAction)
        let redCarpet = dark.sample(gold.foreground).ratio(over: dark.sample(gold.fill))
        let driveIn = light.sample(blue.foreground).ratio(over: light.sample(blue.fill))
        #expect(abs(redCarpet - 13.49) < 0.03)
        #expect(abs(driveIn - 8.27) < 0.03)
        #expect(dark.sample(.white).ratio(over: dark.sample(gold.fill)) < 1.5)
    }

    @Test func manualAccentRetainsPassingColorsAndRepairsBothExtremes() {
        for scheme in [ColorScheme.light, .dark] {
            let context = AppearanceTestContext(scheme)
            let dark = scheme == .dark
            let surface: Color = dark ? .black : .white
            let passing: Color = dark ? .white : .black
            for color in [surface, passing] {
                let result = AppearanceAccentContrast.adjusted(
                    color, in: context.environment, dark: dark,
                    increasedContrast: true, against: [surface]
                )
                let sample = context.sample(result)
                let ratio = sample.ratio(over: context.sample(surface))
                #expect(ratio >= 6.99)
                if color == passing {
                    #expect(sample.bytes == context.sample(passing).bytes)
                }
            }
        }
    }

    private func check(_ palette: AppearancePalette, in context: AppearanceTestContext,
                       label: String, accentMinimum: Double = 4.5) throws {
        let action = try #require(palette.primaryAction)
        let surfaces = [palette.canvas, palette.card, palette.inset,
                        palette.header, palette.softAccent, palette.dateSurface]
        let roles: [(String, Color, Double)] = [
            ("text", palette.text, 4.5), ("metadata", palette.metadata, 4.5),
            ("accent", palette.accent, accentMinimum), ("action boundary", action.fill, 3),
            ("outline", palette.controlOutline, 3), ("separator", palette.separator, 3)
        ]
        for (index, color) in surfaces.enumerated() {
            let base = context.sample(color)
            try #require(base.opacity == 1)
            for (name, ink, minimum) in roles {
                let ratio = context.sample(ink).ratio(over: base)
                #expect(ratio >= minimum, "\(label) · surface \(index) · \(name) · \(ratio)")
            }
        }
        for pair in [action, palette.selection] {
            let fill = context.sample(pair.fill)
            try #require(fill.opacity == 1)
            let ratio = context.sample(pair.foreground).ratio(over: fill)
            #expect(ratio >= accentMinimum, "\(label) · label on fill · \(ratio)")
        }
    }
}
