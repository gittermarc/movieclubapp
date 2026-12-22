import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppearancePresetProfileTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func sixStableIdentifiersAndDistinctConfigurationsMatchTheDesign() {
        let presets = Preset.allCases
        let identifiers = presets.map(\.rawValue)
        #expect(identifiers == ["blockbuster", "filmNoir", "festivalCut", "neonNight", "redCarpet", "driveIn"])
        for (index, preset) in presets.enumerated() {
            for other in presets.dropFirst(index + 1) {
                #expect(preset.configuration != other.configuration)
            }
        }
        #expect(Preset.redCarpet.title == "Red Carpet")
        #expect(Preset.redCarpet.subtitle == "Samtrot und Gold zur Premiere")
        #expect(Preset.redCarpet.systemImage == "trophy.fill")
        #expect(Preset.driveIn.title == "Drive-In")
        #expect(Preset.driveIn.subtitle == "Sommerabend im Autokino")
        #expect(Preset.driveIn.systemImage == "car.fill")
        let carpet = Preset.redCarpet.configuration
        #expect(carpet.surfaceStyle == .redCarpet && carpet.colorScheme == .dark)
        #expect(carpet.accentColor == .champagne && carpet.fontDesign == .serif)
        #expect(carpet.uiDensity == .cozy && carpet.cornerStyle == .rounded)
        #expect(carpet.cardStyle == .cards && carpet.posterGridDensity == .large)
        #expect(carpet.ratingBadgeStyle == .starAndNumber)
        let drive = Preset.driveIn.configuration
        #expect(drive.surfaceStyle == .driveIn && drive.colorScheme == .light)
        #expect(drive.accentColor == .cobalt && drive.fontDesign == .rounded)
        #expect(drive.uiDensity == .normal && drive.cornerStyle == .extraRounded)
        #expect(drive.cardStyle == .plain && drive.posterGridDensity == .normal)
        #expect(drive.ratingBadgeStyle == .averagePrefix)
        for profile in [carpet, drive] {
            #expect(profile.showRatings && profile.showTMDbRatingsInLists)
            #expect(profile.showMovieYearInLists && profile.showWatchedDate)
            #expect(profile.showPosterInCompactList)
            #expect(!profile.showWatchedLocation && !profile.showSuggestedBy)
        }
    }

    @Test func allOrderedTransitionsPreserveTheIndependentChoices() {
        for mode in RatingDisplayMode.allCases {
            for source in Preset.allCases {
                for destination in Preset.allCases {
                    let display = DisplaySettings.transient()
                    let activity = mode == .ratingAverage
                    display.ratingDisplayMode = mode
                    display.showGroupActivityCard = activity
                    display.applyPreset(source)
                    display.applyPreset(destination)
                    #expect(display.currentPreset == destination, "\(source) → \(destination)")
                    #expect(display.surfaceStyle == destination.configuration.surfaceStyle)
                    #expect(display.ratingDisplayMode == mode)
                    #expect(display.showGroupActivityCard == activity)
                }
            }
        }
    }

    @Test func manualEditsKeepSurfacesAndRestoringTheLastDifferenceRecoversThePreset() {
        for preset in [Preset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let original = preset.configuration
            display.cardStyle = original.cardStyle == .plain ? .cards : .plain
            #expect(display.currentPreset == nil)
            display.fontDesign = .system
            display.cardStyle = original.cardStyle
            #expect(display.currentPreset == nil)
            display.colorScheme = .system
            display.fontDesign = original.fontDesign
            #expect(display.currentPreset == nil)
            display.accentColor = preset == .redCarpet ? .yellow : .blue
            display.colorScheme = original.colorScheme
            #expect(display.currentPreset == nil)
            #expect(display.surfaceStyle == original.surfaceStyle)
            display.accentColor = original.accentColor
            #expect(display.currentPreset == preset)
            display.showSuggestedBy = true
            #expect(display.currentPreset == nil)
            display.showSuggestedBy = false
            #expect(display.currentPreset == preset)
            display.resetToDefaults()
            #expect(display.surfaceStyle == .standard)
            #expect(display.accentColor == .system)
            #expect(display.currentPreset == nil)
        }
    }
}
