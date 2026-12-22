import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ThemeArchiveJourneyTests {
    private typealias Keys = DisplaySettings.Keys

    @Test func legacyDefaultsAndAllSixDesignsKeepIndependentValuesUntilCompleteReset() throws {
        let files = DataSafetyResources(component: "theme-series")
        defer { try? files.dispose() }
        let defaults = files.defaults
        let viewKey = "ContentView_ViewStyle"
        let viewStyle = MovieViewStyle.posterGrid.rawValue
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        defaults.set(viewStyle, forKey: viewKey)
        defaults.set("fazitAverage", forKey: Keys.ratingDisplayMode)
        defaults.set(false, forKey: Keys.showGroupActivityCard)
        defaults.set("yellow", forKey: Keys.accentColor)

        func open() -> DisplaySettings {
            DisplaySettings(defaults: defaults, archive: DisplaySettingsArchive(root: files.rootURL))
        }
        var state = open()
        #expect(state.surfaceStyle == .standard && state.accentColor == .yellow)
        #expect(defaults.object(forKey: Keys.surfaceStyle) == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))

        for preset in DisplaySettings.AppearancePreset.allCases {
            state.applyPreset(preset)
            #expect(state.currentPreset == preset && !state.hasStorageError)
            #expect(defaults.string(forKey: viewKey) == viewStyle)
            state = open()
            #expect(state.currentPreset == preset && state.surfaceStyle == preset.configuration.surfaceStyle)
            #expect(state.ratingDisplayMode == .fazitAverage && !state.showGroupActivityCard)
            if state.surfaceStyle != .standard {
                state.showMovieYearInLists = false
                defaults.set(true, forKey: Keys.showMovieYearInLists)
                defaults.set("standard", forKey: Keys.surfaceStyle)
                state = open()
                #expect(state.currentPreset == nil && !state.showMovieYearInLists)
                #expect(state.surfaceStyle == preset.configuration.surfaceStyle)
                state.showMovieYearInLists = true
                #expect(state.currentPreset == preset)
            }
        }

        state.showPosterInCompactList = false
        state.showWatchedDate = false
        state.showRatings = false
        state.showTMDbRatingsInLists = false
        state.resetToDefaults()
        #expect(state.currentPreset == nil && !state.hasStorageError)
        let expected = values(DisplaySettings.transient())
        #expect(values(state) == expected)
        let data = try Data(contentsOf: url)
        let document = try JSONDecoder().decode(Saved.self, from: data)
        #expect(document.version == 1)
        #expect(document.choices == expected)
        let restarted = open()
        #expect(values(restarted) == expected)
        #expect(defaults.string(forKey: viewKey) == viewStyle)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == data)
    }

    private struct Saved: Decodable {
        let version: Int
        let choices: [String: DisplaySettingsArchive.Value]
    }

    private func values(_ state: DisplaySettings) -> [String: DisplaySettingsArchive.Value] {
        [
            Keys.surfaceStyle: .text(state.surfaceStyle.rawValue),
            Keys.colorScheme: .text(state.colorScheme.rawValue),
            Keys.accentColor: .text(state.accentColor.rawValue),
            Keys.fontDesign: .text(state.fontDesign.rawValue),
            Keys.uiDensity: .text(state.uiDensity.rawValue),
            Keys.cornerStyle: .text(state.cornerStyle.rawValue),
            Keys.cardStyle: .text(state.cardStyle.rawValue),
            Keys.posterGridDensity: .text(state.posterGridDensity.rawValue),
            Keys.ratingDisplayMode: .text(state.ratingDisplayMode.rawValue),
            Keys.ratingBadgeStyle: .text(state.ratingBadgeStyle.rawValue),
            Keys.showMovieYearInLists: .flag(state.showMovieYearInLists),
            Keys.showWatchedDate: .flag(state.showWatchedDate),
            Keys.showRatings: .flag(state.showRatings),
            Keys.showTMDbRatingsInLists: .flag(state.showTMDbRatingsInLists),
            Keys.showWatchedLocation: .flag(state.showWatchedLocation),
            Keys.showSuggestedBy: .flag(state.showSuggestedBy),
            Keys.showPosterInCompactList: .flag(state.showPosterInCompactList),
            Keys.showGroupActivityCard: .flag(state.showGroupActivityCard)
        ]
    }
}
