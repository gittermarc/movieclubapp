internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightThemeTests {
    private typealias Status = ParticipantStatusPill.Status
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func calendarAndChoiceInkUseTheActualNestedBackgrounds() {
        let settings = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            settings.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high, opaque: high)
                    for accent in DisplaySettings.AccentColorPreference.allCases {
                        settings.accentColor = accent
                        let palette = context.resolve(settings.surfaceStyle, settings, accent: .currentSetting)
                        checkCalendar(palette, in: context)
                        checkChoices(palette, in: context)
                        #expect(settings.accentColor == accent)
                    }
                }
            }
        }
        #expect(settings.defaults == nil)
    }

    @Test func participationAlwaysHasNamesAndDistinctSymbols() {
        let states: [Status] = [.accepted, .declined, .pending, .needsAnswer]
        let names = states.map { $0.title }
        let symbols = states.map { $0.systemImage }
        #expect(names == ["Dabei", "Nein", "Offen", "Erneute Antwort nötig"])
        #expect(Set(symbols).count == states.count)
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.dark, .light] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high)
                    let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                    for status in states {
                        let pair = status.colors(in: palette)
                        let fill = context.sample(pair.fill)
                        #expect(fill.opacity == 1)
                        #expect(context.sample(pair.foreground).ratio(over: fill) >= 4.5)
                        if palette.style == .driveIn {
                            #expect(pair.foreground != palette.ornament)
                        }
                    }
                }
            }
        }
    }

    @Test func previousPresetsKeepTheNativeSurfacePath() {
        let display = DisplaySettings.transient()
        for preset in [Preset.blockbuster, .filmNoir, .festivalCut, .neonNight] {
            display.applyPreset(preset)
            for reduced in [false, true] {
                let context = AppearanceTestContext(.dark, opaque: reduced)
                let resolved = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                #expect(resolved.shellSurface == nil)
                #expect(resolved.usesSystemMaterial == !reduced)
            }
        }
    }

    private func checkCalendar(_ palette: AppearancePalette, in context: AppearanceTestContext) {
        for selected in [false, true] {
            for today in [false, true] {
                let day = palette.calendarDayColors(selected: selected, today: today)
                let fill = context.sample(day.fill)
                #expect(fill.opacity == 1)
                #expect(context.sample(day.text).ratio(over: fill) >= 4.5)
                #expect(context.sample(day.secondary).ratio(over: fill) >= 4.5)
                #expect(context.sample(day.marker).ratio(over: fill) >= 3)
                #expect(context.sample(day.border).ratio(over: context.sample(palette.card)) >= 3)
                if selected {
                    #expect(day.fill == palette.selection.fill)
                    #expect(day.marker == palette.selection.foreground)
                } else if today {
                    #expect(day.fill == palette.dateSurface)
                }
            }
        }
    }

    private func checkChoices(_ palette: AppearancePalette, in context: AppearanceTestContext) {
        let colors = MovieNightColors(palette: palette, highContrast: context.access.increasedContrast)
        for enabled in [false, true] {
            for selected in [false, true] {
                let pair = colors.choice(selected: selected, enabled: enabled)
                #expect(context.sample(pair.foreground).ratio(over: context.sample(pair.fill)) >= 4.5)
                if !enabled {
                    #expect(pair.fill == palette.inset && pair.foreground == palette.metadata)
                }
            }
            for kind in [AppearanceActionKind.primary, .secondary] {
                let action = palette.actionColors(kind, enabled: enabled)
                if let action {
                    #expect(context.sample(action.foreground).ratio(over: context.sample(action.fill)) >= 4.5)
                } else {
                    Issue.record("Für die gestaltete Aktion fehlt das Farbpaar.")
                }
                #expect(palette.actionColors(kind, enabled: enabled, role: .destructive) == nil)
            }
        }
    }
}
