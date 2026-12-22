import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct TransientDisplaySettingsTests {
    @Test func independentLayoutHostsKeepEditsInMemory() {
        let first = DisplaySettings.transient()
        let second = DisplaySettings.transient()
        #expect(first !== second)
        #expect(first.defaults == nil)
        #expect(first.archive == nil)
        #expect(first.launchProbe == nil)
        first.applyPreset(.filmNoir)
        first.surfaceStyle = .redCarpet
        first.showMovieYearInLists = false
        first.loadFromDefaults()
        first.retrySavingIfNeeded()
        #expect(first.colorScheme == .dark)
        #expect(first.surfaceStyle == .redCarpet)
        #expect(!first.showMovieYearInLists)
        #expect(!first.hasStorageError)
        #expect(second.colorScheme == DisplaySettings.defaultColorScheme)
        #expect(second.surfaceStyle == .standard)
        #expect(second.showMovieYearInLists)
        first.resetToDefaults()
        #expect(first.surfaceStyle == .standard)
        #expect(first.colorScheme == second.colorScheme)
        #expect(first.showMovieYearInLists == second.showMovieYearInLists)
    }

    @Test func eachMeasurementCanDiscardItsLocalChanges() {
        for _ in 0..<32 {
            let display = DisplaySettings.transient()
            #expect(display.defaults == nil)
            #expect(display.cardStyle == DisplaySettings.defaultCardStyle)
            #expect(display.cornerStyle == DisplaySettings.defaultCornerStyle)
            display.cardStyle = .plain
            display.cornerStyle = .square
            #expect(display.cardStyle == .plain && display.cornerStyle == .square)
        }
    }
}
