#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct SettingsThemeTests {
    @Test func mountedSettingsKeepsOneCacheMeasurementAndDoesNotDiscoverGroups() async throws {
        let f = try RatingContinuationTestFixture(useCloud: false)
        defer { f.dispose() }
        let reader = GroupDiscoveryTestReader()
        let groups = CloudKitGroupStore(reader: reader, defaults: f.resources.defaults,
                                        notificationCenter: NotificationCenter())
        let reads = TestEventCounter()
        let clears = TestEventCounter()
        let service = SettingsCacheService(read: {
            reads.increment()
            return .complete(bytes: 1234)
        }, clear: { clears.increment() })
        let model = SettingsCacheViewModel(service: service)
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let probe = AppearanceHostProbe()
        let page = NavigationStack {
            SettingsView(host: .compatibility, cacheState: model)
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination, host: .compatibility)
                }
        }
        .background { AppearanceHostedPage(sink: probe).hidden() }
        .environmentObject(f.movies)
        .environmentObject(f.users)
        .environmentObject(groups)
        .environmentObject(NetworkMonitor(isolatedConnection: false))
        .movieClubAppearance(display)
        .environment(\.colorScheme, .dark)
        let window = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 720))
        defer { window.close() }
        try await window.show()
        try await dataSafetyEventually("Die erste Cachemessung muss vollständig veröffentlicht sein.") {
            model.measurement == .complete(bytes: 1234) && probe.sample?.canvas == [27, 11, 20]
        }
        let initial = try #require(probe.sample)
        let generation = service.generation
        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            display.surfaceStyle = style
            let expected = style == .driveIn ? [9, 22, 50] : initial.canvas
            try await dataSafetyEventually("Die geöffnete Ansicht muss die neue Fläche übernehmen.") {
                probe.sample?.canvas == expected
            }
            window.view.layoutIfNeeded()
            #expect(probe.sample?.identity == initial.identity)
            #expect(service.generation == generation && !model.isLoading && !model.isClearing)
            #expect(model.measurement == .complete(bytes: 1234))
            #expect(reads.value == 1 && clears.value == 0)
            #expect(reader.accountsEntered.value == 0 && reader.requestedScopes.isEmpty)
        }
        // Positive control for the same instrumented owner.
        await model.refresh()?.value
        #expect(reads.value == 2 && clears.value == 0)
    }

    @Test func storageWarningCanBeRetriedInTheSameAppearancePage() async throws {
        let files = DataSafetyResources(component: "settings-theme")
        defer { try? files.dispose() }
        let access = SettingsArchiveAccess()
        let archive = DisplaySettingsArchive(root: files.rootURL, allowsAccess: { access.allowed })
        let display = DisplaySettings(defaults: files.defaults, archive: archive)
        display.applyPreset(.redCarpet)
        try #require(display.hasStorageError)
        let page = NavigationStack { AppearanceSettingsView() }
            .environmentObject(display)
            .environment(\.colorScheme, .dark)
        let window = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 720))
        defer { window.close() }
        try await window.show()
        display.applyPreset(.driveIn)
        window.view.layoutIfNeeded()
        display.retrySavingIfNeeded()
        #expect(display.hasStorageError && display.currentPreset == .driveIn)
        #expect(files.defaults.object(forKey: DisplaySettings.Keys.surfaceStyle) == nil)
        access.allowed = true
        display.retrySavingIfNeeded()
        window.view.layoutIfNeeded()
        #expect(!display.hasStorageError && display.currentPreset == .driveIn)
        let restored = DisplaySettings(defaults: files.defaults, archive: DisplaySettingsArchive(root: files.rootURL))
        #expect(restored.currentPreset == .driveIn && !restored.hasStorageError)
        #expect(window.appearances == 1 && window.departures == 0)
    }

    @Test func longValueAndFeedbackGrowInBothThemesAndAnExistingPreset() throws {
        let display = DisplaySettings.transient()
        let long = String(repeating: "Filmgruppe im Lichtspielhaus am Stadtrand ", count: 4)
        for preset in [DisplaySettings.AppearancePreset.filmNoir, .redCarpet, .driveIn] {
            display.applyPreset(preset)
            let content = VStack(alignment: .leading) {
                SettingsValueRow(title: "Sammlung", value: long)
                SettingsValueRow(title: "Streaming-Land", value: "Automatisch (Deutschland)", symbol: "globe")
                SettingsToastView(message: "Bereinigung ausgeführt. Cachegröße wird neu ermittelt.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .modifier(SettingsAppearanceBoundary())
            .environmentObject(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            let regular = try RatingQualityLayoutSupport.measure(content, width: 280)
            let large = try RatingQualityLayoutSupport.measure(content, width: 280, size: .accessibility5, opaque: true)
            #expect(regular.width <= 281 && large.width <= 281)
            #expect(regular.height > 100 && large.height.isFinite && large.height > regular.height)
        }
    }
}

@MainActor
private final class SettingsArchiveAccess {
    var allowed = false
}
#endif
