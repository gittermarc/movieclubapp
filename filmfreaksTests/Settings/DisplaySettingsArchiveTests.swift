import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DisplaySettingsArchiveTests {
    private typealias Keys = DisplaySettings.Keys

    private func open(_ resources: DataSafetyResources) -> DisplaySettings {
        DisplaySettings(defaults: resources.defaults, archive: DisplaySettingsArchive(root: resources.rootURL))
    }

    @Test func launchIsReadOnlyAndOnlyEditedKeysOverrideDefaults() throws {
        let files = DataSafetyResources(component: "display-overlay")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        files.defaults.set("dark", forKey: Keys.colorScheme)
        let settings = open(files)
        #expect(settings.colorScheme == .dark)
        #expect(settings.surfaceStyle == .standard)
        #expect(files.defaults.object(forKey: Keys.surfaceStyle) == nil)
        #expect(settings.showMovieYearInLists)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(files.defaults.object(forKey: Keys.showMovieYearInLists) == nil)

        settings.showMovieYearInLists = false
        #expect(!settings.hasStorageError)
        let saved = try Data(contentsOf: url)
        #expect(settings.archive?.value(for: Keys.surfaceStyle) == nil)
        #expect(files.defaults.object(forKey: Keys.showMovieYearInLists) as? Bool == false)
        files.defaults.set("driveIn", forKey: Keys.surfaceStyle)
        files.defaults.set(true, forKey: Keys.showMovieYearInLists)
        files.defaults.set("light", forKey: Keys.colorScheme)
        let restarted = open(files)
        #expect(restarted.surfaceStyle == .driveIn)
        #expect(restarted.archive?.value(for: Keys.surfaceStyle) == nil)
        #expect(!restarted.showMovieYearInLists)
        #expect(restarted.colorScheme == .light)
        #expect(files.defaults.bool(forKey: Keys.showMovieYearInLists))
        let afterLaunch = try Data(contentsOf: url)
        #expect(afterLaunch == saved)
        files.defaults.removeObject(forKey: Keys.showMovieYearInLists)
        let third = open(files)
        #expect(!third.showMovieYearInLists)
        third.showMovieYearInLists = true
        let fourth = open(files)
        #expect(fourth.showMovieYearInLists)
    }

    @Test func nestedBatchDefersSurfaceAndRelaunchIgnoresAStaleMirror() throws {
        let files = DataSafetyResources(component: "display-surface-batch")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        let settings = open(files)
        settings.beginDisplayBatch()
        settings.applyPreset(.filmNoir)
        settings.surfaceStyle = .redCarpet
        settings.retrySavingIfNeeded()
        settings.loadFromDefaults()
        #expect(settings.surfaceStyle == .redCarpet)
        #expect(settings.currentPreset == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(files.defaults.object(forKey: Keys.surfaceStyle) == nil)
        settings.finishDisplayBatch()
        #expect(!settings.hasStorageError)
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "redCarpet")
        let saved = try Data(contentsOf: url)
        let object = try JSONSerialization.jsonObject(with: saved)
        let document = try #require(object as? [String: Any])
        #expect(document["version"] as? Int == 1)
        let choices = try #require(document["choices"] as? [String: Any])
        #expect(choices["DisplaySettings_SurfaceStyle"] != nil)
        files.defaults.set("driveIn", forKey: Keys.surfaceStyle)
        let restarted = open(files)
        #expect(restarted.surfaceStyle == .redCarpet)
        #expect(restarted.archive?.value(for: Keys.surfaceStyle) == .text("redCarpet"))
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "driveIn")
        let afterLaunch = try Data(contentsOf: url)
        #expect(afterLaunch == saved)
        restarted.resetToDefaults()
        #expect(open(files).surfaceStyle == .standard)
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "standard")
    }

    @Test func unsupportedSurfaceValuesOutrankDefaultsAndSurviveUnrelatedEdits() throws {
        let files = DataSafetyResources(component: "display-surface-unknown")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        let archive = DisplaySettingsArchive(root: files.rootURL)
        for value in [DisplaySettingsArchive.Value.text("future"), .flag(true)] {
            archive.stage(value, for: Keys.surfaceStyle)
            archive.commit(mirroringTo: files.defaults)
            files.defaults.set("driveIn", forKey: Keys.surfaceStyle)
            let before = try Data(contentsOf: url)
            let settings = open(files)
            #expect(settings.surfaceStyle == .standard)
            #expect(!settings.hasStorageError)
            let after = try Data(contentsOf: url)
            #expect(before == after)
            settings.showRatings.toggle()
            let restarted = open(files)
            #expect(restarted.archive?.value(for: Keys.surfaceStyle) == value)
            #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "driveIn")
        }
    }

    @Test func presetRatingModeAndResetSurviveLossOfAllDisplayDefaults() {
        let files = DataSafetyResources(component: "display-preset")
        let empty = DataSafetyResources(component: "display-other")
        defer {
            try? files.dispose()
            try? empty.dispose()
        }
        let settings = open(files)
        settings.showGroupActivityCard = false
        settings.surfaceStyle = .redCarpet
        settings.ratingDisplayMode = .fazitAverage
        settings.applyPreset(.filmNoir)
        let restarted = DisplaySettings(defaults: empty.defaults, archive: DisplaySettingsArchive(root: files.rootURL))
        #expect(restarted.currentPreset == .filmNoir)
        #expect(restarted.surfaceStyle == .standard)
        #expect(restarted.ratingDisplayMode == .fazitAverage)
        #expect(!restarted.showGroupActivityCard)
        #expect(empty.defaults.object(forKey: Keys.colorScheme) == nil)
        #expect(open(empty).colorScheme == .system)
        restarted.resetToDefaults()
        let reset = open(files)
        #expect(reset.colorScheme == .system)
        #expect(reset.showWatchedLocation)
        #expect(reset.ratingDisplayMode == .ratingAverage)
        #expect(reset.showGroupActivityCard)
    }

    @Test func newProfilesAndManualAccentsSurviveRestartWithStaleDefaults() throws {
        let files = DataSafetyResources(component: "display-new-profiles")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        files.defaults.set(MovieViewStyle.compactList.rawValue, forKey: "ContentView_ViewStyle")
        for mode in RatingDisplayMode.allCases {
            for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
                let display = open(files)
                display.ratingDisplayMode = mode
                display.showGroupActivityCard = false
                display.applyPreset(preset)
                try #require(!display.hasStorageError)
                let saved = try Data(contentsOf: url)
                files.defaults.set("standard", forKey: Keys.surfaceStyle)
                files.defaults.set("orange", forKey: Keys.accentColor)
                let restarted = open(files)
                #expect(restarted.currentPreset == preset)
                #expect(restarted.ratingDisplayMode == mode)
                #expect(!restarted.showGroupActivityCard)
                #expect(files.defaults.string(forKey: Keys.accentColor) == "orange")
                let afterReading = try Data(contentsOf: url)
                #expect(afterReading == saved)
                restarted.accentColor = preset == .redCarpet ? .cobalt : .champagne
                let custom = open(files)
                #expect(custom.currentPreset == nil)
                #expect(custom.surfaceStyle == preset.configuration.surfaceStyle)
                #expect(custom.accentColor == restarted.accentColor)
                custom.accentColor = preset.configuration.accentColor
                #expect(open(files).currentPreset == preset)
                custom.resetToDefaults()
                let reset = open(files)
                #expect(reset.surfaceStyle == .standard)
                #expect(reset.accentColor == .system)
                #expect(files.defaults.string(forKey: "ContentView_ViewStyle") == MovieViewStyle.compactList.rawValue)
            }
        }
    }

    @Test func failedBatchRetainsEditsForAnExplicitRetry() throws {
        let files = DataSafetyResources(component: "display-retry")
        defer { try? files.dispose() }
        let disk = PersistenceCheckpointTestFileAccess()
        let archive = DisplaySettingsArchive(root: files.rootURL, disk: disk)
        let settings = DisplaySettings(defaults: files.defaults, archive: archive)
        settings.applyPreset(.blockbuster)
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        let before = try Data(contentsOf: url)
        disk.failWrites = true
        settings.surfaceStyle = .driveIn
        #expect(archive.value(for: Keys.surfaceStyle) == .text("driveIn"))
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "standard")
        settings.applyPreset(.filmNoir)
        settings.ratingDisplayMode = .fazitAverage
        #expect(settings.hasStorageError)
        #expect(settings.currentPreset == .filmNoir)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == before)
        #expect(open(files).currentPreset == .blockbuster)
        #expect(archive.value(for: Keys.surfaceStyle) == .text("standard"))
        disk.failWrites = false
        settings.retrySavingIfNeeded()
        #expect(!settings.hasStorageError)
        let recovered = open(files)
        #expect(recovered.currentPreset == .filmNoir)
        #expect(recovered.surfaceStyle == .standard)
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "standard")
        #expect(recovered.ratingDisplayMode == .fazitAverage)
    }

    @Test func deniedAccessDefersEditsAndRestoresUntouchedValuesOnUnlock() {
        let files = DataSafetyResources(component: "display-access")
        defer { try? files.dispose() }
        let existing = open(files)
        existing.showMovieYearInLists = false
        existing.surfaceStyle = .driveIn
        files.defaults.removeObject(forKey: Keys.showMovieYearInLists)
        let access = Access()
        let archive = DisplaySettingsArchive(root: files.rootURL, allowsAccess: { access.allowed })
        let settings = DisplaySettings(defaults: files.defaults, archive: archive)
        #expect(settings.hasStorageError)
        settings.showWatchedDate = false
        settings.surfaceStyle = .redCarpet
        #expect(settings.surfaceStyle == .redCarpet)
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "driveIn")
        #expect(files.defaults.object(forKey: Keys.showWatchedDate) == nil)
        access.allowed = true
        settings.retrySavingIfNeeded()
        #expect(!settings.hasStorageError)
        #expect(!settings.showMovieYearInLists)
        #expect(!settings.showWatchedDate)
        #expect(settings.surfaceStyle == .redCarpet)
        #expect(files.defaults.string(forKey: Keys.surfaceStyle) == "redCarpet")
        let reloaded = open(files)
        #expect(reloaded.surfaceStyle == .redCarpet)
        #expect(!reloaded.showMovieYearInLists)
        #expect(!reloaded.showWatchedDate)
    }

    private final class Access {
        var allowed = false
    }

    @Test(arguments: ["invalid", #"{"version":2,"choices":{}}"#])
    func unreadableOrNewerDocumentsAreNeverOverwritten(content: String) throws {
        let files = DataSafetyResources(component: "display-preserve")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(DisplaySettingsArchive.fileName)
        let original = Data(content.utf8)
        try original.write(to: url, options: .atomic)
        let settings = open(files)
        #expect(settings.hasStorageError)
        #expect(settings.surfaceStyle == .standard)
        settings.surfaceStyle = .driveIn
        settings.showMovieYearInLists = false
        settings.retrySavingIfNeeded()
        #expect(settings.surfaceStyle == .driveIn)
        #expect(files.defaults.object(forKey: Keys.surfaceStyle) == nil)
        #expect(!settings.showMovieYearInLists)
        #expect(settings.hasStorageError)
        let result = try Data(contentsOf: url)
        #expect(result == original)
        #expect(files.defaults.object(forKey: Keys.showMovieYearInLists) == nil)
    }
}
