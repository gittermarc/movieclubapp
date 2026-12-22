import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DisplaySettingsHydrationTests {
    @Test func initialLoadAndReloadKeepMissingAndUnknownPreferencesIntact() throws {
        let resources = DataSafetyResources(component: "display-hydration")
        defer { try? resources.dispose() }
        let defaults = resources.defaults
        let suite = resources.suiteName
        let before = defaults.persistentDomain(forName: suite) ?? [:]
        let settings = DisplaySettings(defaults: defaults)
        #expect(settings.surfaceStyle == .standard)
        let initial = defaults.persistentDomain(forName: suite) ?? [:]
        #expect((initial as NSDictionary).isEqual(before as NSDictionary))

        defaults.set("future-theme", forKey: DisplaySettings.Keys.colorScheme)
        defaults.set("future-surface", forKey: DisplaySettings.Keys.surfaceStyle)
        defaults.set(false, forKey: DisplaySettings.Keys.showRatings)
        let stored = try #require(defaults.persistentDomain(forName: suite))
        settings.loadFromDefaults()
        #expect(settings.colorScheme == DisplaySettings.defaultColorScheme)
        #expect(settings.surfaceStyle == .standard)
        #expect(!settings.showRatings)
        let reloaded = try #require(defaults.persistentDomain(forName: suite))
        #expect((reloaded as NSDictionary).isEqual(stored as NSDictionary))

        settings.colorScheme = .dark
        #expect(defaults.string(forKey: DisplaySettings.Keys.surfaceStyle) == "future-surface")
        settings.surfaceStyle = .driveIn
        settings.accentColor = .brown
        settings.colorScheme = .system
        #expect(settings.surfaceStyle == .driveIn)
        settings.colorScheme = .dark
        settings.showRatings = true
        #expect(defaults.string(forKey: DisplaySettings.Keys.colorScheme) == "dark")
        #expect(defaults.bool(forKey: DisplaySettings.Keys.showRatings))
        #expect(defaults.string(forKey: DisplaySettings.Keys.surfaceStyle) == "driveIn")
        let restarted = DisplaySettings(defaults: defaults)
        #expect(restarted.surfaceStyle == .driveIn)
        #expect(restarted.accentColor == .brown)
        #expect(restarted.colorScheme == .dark)
        #expect(restarted.showRatings)
    }
}
