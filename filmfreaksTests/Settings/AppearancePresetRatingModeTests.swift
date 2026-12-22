import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppearancePresetRatingModeTests {
    @Test func everyPresetPreservesBothRatingModesAndIsRecognizedAfterReload() throws {
        for preset in DisplaySettings.AppearancePreset.allCases {
            for mode in RatingDisplayMode.allCases {
                let suite = try TestUserDefaultsSuite(prefix: "filmfreaks.tests.preset-mode")
                let viewStyle: MovieViewStyle = mode == .ratingAverage ? .posterGrid : .compactList
                suite.defaults.set(viewStyle.rawValue, forKey: "ContentView_ViewStyle")
                let settings = DisplaySettings(defaults: suite.defaults)
                settings.ratingDisplayMode = mode
                settings.showGroupActivityCard = false
                settings.surfaceStyle = .driveIn

                settings.applyPreset(preset)

                #expect(settings.surfaceStyle == preset.configuration.surfaceStyle)
                #expect(!settings.showGroupActivityCard)
                #expect(settings.ratingDisplayMode == mode)
                #expect(suite.defaults.string(forKey: DisplaySettings.Keys.ratingDisplayMode) == mode.rawValue)
                #expect(settings.currentPreset == preset)
                let reloaded = DisplaySettings(defaults: suite.defaults)
                #expect(reloaded.surfaceStyle == preset.configuration.surfaceStyle)
                #expect(!reloaded.showGroupActivityCard)
                #expect(reloaded.ratingDisplayMode == mode)
                #expect(reloaded.currentPreset == preset)
                #expect(suite.defaults.string(forKey: "ContentView_ViewStyle") == viewStyle.rawValue)
            }
        }
    }

    @Test func legacyPresetsRestoreStandardAndRecognizeOnlyAnExactSurfaceMatch() {
        let settings = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.blockbuster, .filmNoir, .festivalCut, .neonNight] {
            settings.surfaceStyle = .redCarpet
            settings.applyPreset(preset)
            #expect(settings.surfaceStyle == .standard)
            #expect(settings.currentPreset == preset)
            settings.surfaceStyle = .driveIn
            #expect(settings.currentPreset == nil)
            settings.showMovieYearInLists.toggle()
            #expect(settings.surfaceStyle == .driveIn)
            settings.showMovieYearInLists.toggle()
            settings.surfaceStyle = .standard
            #expect(settings.currentPreset == preset)
        }
    }

    @Test func changingOnlyTheManualRatingModeKeepsTheSelectedDesign() throws {
        for preset in DisplaySettings.AppearancePreset.allCases {
            let suite = try TestUserDefaultsSuite(prefix: "filmfreaks.tests.preset-manual-mode")
            let settings = DisplaySettings(defaults: suite.defaults)
            settings.applyPreset(preset)

            settings.ratingDisplayMode = .fazitAverage
            #expect(settings.currentPreset == preset)
            settings.ratingDisplayMode = .ratingAverage
            #expect(settings.currentPreset == preset)
            #expect(DisplaySettings(defaults: suite.defaults).ratingDisplayMode == .ratingAverage)

            settings.showMovieYearInLists.toggle()
            #expect(settings.currentPreset == nil)
        }
    }

    @Test func startupKeepsTheStoredRatingModeWithoutApplyingAPreset() throws {
        let suite = try TestUserDefaultsSuite(prefix: "filmfreaks.tests.preset-startup")
        suite.defaults.set(RatingDisplayMode.fazitAverage.rawValue, forKey: DisplaySettings.Keys.ratingDisplayMode)

        let settings = DisplaySettings(defaults: suite.defaults)

        #expect(settings.ratingDisplayMode == .fazitAverage)
        #expect(suite.defaults.string(forKey: DisplaySettings.Keys.ratingDisplayMode) == RatingDisplayMode.fazitAverage.rawValue)
    }

    @Test func explicitResetStillRestoresTheDefaultRatingModeAndAppearance() throws {
        let suite = try TestUserDefaultsSuite(prefix: "filmfreaks.tests.preset-reset")
        let settings = DisplaySettings(defaults: suite.defaults)
        settings.applyPreset(.neonNight)
        settings.surfaceStyle = .redCarpet
        settings.ratingDisplayMode = .fazitAverage
        settings.showGroupActivityCard = false

        settings.resetToDefaults()

        #expect(settings.ratingDisplayMode == DisplaySettings.defaultRatingDisplayMode)
        #expect(settings.colorScheme == DisplaySettings.defaultColorScheme)
        #expect(settings.surfaceStyle == .standard)
        #expect(settings.accentColor == DisplaySettings.defaultAccentColor)
        #expect(settings.showGroupActivityCard == DisplaySettings.defaultShowGroupActivityCard)
        #expect(DisplaySettings(defaults: suite.defaults).ratingDisplayMode == DisplaySettings.defaultRatingDisplayMode)
    }
}
