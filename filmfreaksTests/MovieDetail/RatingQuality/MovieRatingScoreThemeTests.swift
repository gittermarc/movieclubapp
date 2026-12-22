internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieRatingScoreThemeTests {
    @Test func scaleOrderAndMissingValueStayIndependentOfThePreset() {
        let names = ["Action", "Spannung", "Emotion", "Humor", "Musik", "Anspruch", "Erotik"]
        #expect(RatingCriterion.allCases.map(\.rawValue) == names)
        #expect(MovieRatingFazitScale.scoreText(nil) == "Nicht vergeben")
        #expect(MovieRatingFazitScale.scoreText(0) == "Nicht vergeben")
        #expect(MovieRatingFazitScale.color(for: 0) == MovieRatingFazitScale.color(for: nil))
        let stops = [1, 3, 5, 7, 10].map { MovieRatingFazitScale.color(for: $0) }
        #expect(MovieRatingFazitScale.gradientColors == stops)
        for score in 1..<11 {
            let original = Color(hue: Double(score - 1) / 9 * 0.33, saturation: 0.82, brightness: 0.92)
            #expect(MovieRatingFazitScale.color(for: score) == original)
            #expect(MovieRatingFazitScale.scoreText(score) == "\(score) / 10")
        }
    }

    @Test func verdictFillsKeepTheirHueWithContrastingNumbersAndTrack() {
        forEachAppearance { context, colors in
            let background = context.sample(colors.palette?.inset ?? Color(.secondarySystemBackground))
            for score in 0..<11 {
                let raw = MovieRatingFazitScale.color(for: score)
                let pair = colors.badge(color: raw, selected: score > 0)
                let fill = context.sample(pair.fill)
                let ink = context.sample(pair.foreground)
                #expect(fill.opacity == 1)
                #expect(ink.ratio(over: fill) >= 4.5)
                if score > 0 {
                    #expect(fill.bytes == context.sample(raw).bytes)
                    #expect(context.sample(colors.ink(raw)).ratio(over: background) >= 3)
                } else {
                    #expect(pair.foreground == colors.neutral)
                }
                if score == 6 || score == 10 { #expect(ink.matches(0x000000)) }
            }
        }
    }

    @Test func emptyAndFilledCriterionMarksAndNumbersRemainLegible() {
        forEachAppearance { context, colors in
            let backgrounds: [Color] = [colors.palette?.card ?? Color(.secondarySystemBackground),
                                        colors.palette?.inset ?? Color(.tertiarySystemBackground)]
            for level in 0..<4 {
                let pair = colors.criterionBadge(tint: .yellow, selected: level > 0)
                let ink = context.sample(pair.foreground)
                #expect(ink.ratio(over: context.sample(pair.fill)) >= 4.5)
                for position in 1..<4 {
                    let mark = colors.criterionMark(tint: .yellow, active: position <= level)
                    if position > level { #expect(mark == colors.neutral) }
                    for surface in backgrounds {
                        #expect(context.sample(mark).ratio(over: context.sample(surface)) >= 3)
                    }
                }
            }
        }
    }

    @Test func narrowSlidersAtMaximumTypeNeedNoSettingsObjectAndNeverWrite() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing && runtime.requiresIsolation && !runtime.allowsLiveServices)
        for preset in [DisplaySettings.AppearancePreset.blockbuster, .redCarpet, .driveIn] {
            let settings = DisplaySettings.transient()
            settings.applyPreset(preset)
            let context = AppearanceTestContext(settings.preferredColorScheme ?? .light, high: true, opaque: true)
            let palette = context.resolve(settings.surfaceStyle, settings, accent: .currentSetting)
            let host = MovieClubAppearance(settings: settings, scheme: context.environment.colorScheme,
                                          source: .currentSetting, palette: palette)
            let verdict = slider(title: "Fazit (optional)", value: 0, verdict: true)
            #expect(verdict.displayedValueText == "Nicht vergeben")
            var sliders = [verdict, slider(title: "Fazit (optional)", value: 10, verdict: true)]
            for (index, criterion) in RatingCriterion.allCases.enumerated() {
                let level = index % 4
                let control = slider(title: criterion.rawValue, value: level, verdict: false)
                let label = level == 0 ? "Nicht bewertet" : "\(level) / 3"
                #expect(control.displayedValueText == label)
                sliders.append(control)
            }
            for control in sliders {
                let view = control
                    .environment(\.movieClubAppearance, palette.style == .standard ? nil : host)
                    .environment(\.colorScheme, host.scheme)
                    .environment(\.movieDetailAccessibilityOverride, context.access)
                    .environment(\.dynamicTypeSize, .accessibility5)
                let size = UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 280, height: 20_000))
                #expect(size.width > 0 && size.width <= 280.5)
                #expect(size.height > 44 && size.height < 20_000)
            }
        }
    }

    private func slider(title: String, value: Int, verdict: Bool) -> RatingGlassSlider {
        RatingGlassSlider(title: title, value: .constant(value), range: verdict ? 0...10 : 0...3,
            unselectedValue: 0, unselectedText: verdict ? "Nicht vergeben" : "Nicht bewertet",
            valueText: { verdict ? MovieRatingFazitScale.scoreText($0) : "\($0) / 3" },
            accentColor: { verdict ? MovieRatingFazitScale.color(for: $0) : .yellow },
            spectrumColors: verdict ? MovieRatingFazitScale.gradientColors : []) {
                Issue.record("Layout must not trigger a score change")
            }
    }

    private func forEachAppearance(_ check: (AppearanceTestContext, MovieRatingScoreColors) -> Void) {
        let settings = DisplaySettings.transient()
        for preset in DisplaySettings.AppearancePreset.allCases {
            settings.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(settings.surfaceStyle, settings, accent: .currentSetting)
                        check(context, MovieRatingScoreColors(palette: palette.shellSurface,
                            environment: context.environment, accessibility: context.access))
                    }
                }
            }
        }
    }
}
