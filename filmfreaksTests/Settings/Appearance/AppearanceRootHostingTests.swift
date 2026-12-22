#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct AppearanceRootHostingTests {
    @Test func productionRootUsesTheManualAccentWithoutRewritingIt() async throws {
        let display = DisplaySettings.transient()
        display.surfaceStyle = .driveIn
        display.accentColor = .yellow
        let probe = AppearanceHostProbe()
        let window = try probe.mount(
            AppearanceHostedPage(sink: probe)
                .movieClubAppearance(display)
                .environment(\.colorScheme, .light)
        )
        defer { probe.close(window) }
        try await dataSafetyEventually("Missing live root colors.") {
            probe.sample?.hasRoot == true && probe.label == [255, 255, 255]
        }
        let original = try #require(probe.sample)
        #expect(original.accent != [21, 63, 196])
        #expect(display.accentColor == .yellow)
        display.accentColor = .indigo
        try await dataSafetyEventually("Root tint must follow the actual DisplaySettings object.") {
            probe.sample?.accent != original.accent
        }
        #expect(probe.sample?.identity == original.identity)
        #expect(display.accentColor == .indigo)
    }

    @Test func twoOpenHostsKeepTheirIdentityAndLocalSchemeWithOneSettingsObject() async throws {
        let settings = DisplaySettings.transient()
        settings.surfaceStyle = .redCarpet
        let night = AppearanceHostProbe()
        let day = AppearanceHostProbe()
        let reduced = MovieDetailAccessibilitySettings(
            reduceMotion: true, reduceTransparency: true, increasedContrast: true
        )
        let first = try night.mount(
            AppearanceHostedPage(sink: night)
                .movieClubAppearance(settings, accent: .design)
                .environment(\.colorScheme, .dark)
        )
        defer { night.close(first) }
        let second = try day.mount(
            AppearanceHostedPage(sink: day)
                .environment(\.movieDetailAccessibilityOverride, reduced)
                .environment(\.colorScheme, .light)
                .movieClubAppearance(settings, accent: .design)
                .environment(\.colorScheme, .dark)
        )
        defer { day.close(second) }

        try await dataSafetyEventually("Both effective schemes must be visible.") {
            night.sample?.canvas == [27, 11, 20] && day.sample?.canvas == [255, 244, 236]
                && night.label == [27, 11, 20] && night.progress == [228, 192, 186]
        }
        let a = try #require(night.sample)
        let b = try #require(day.sample)
        #expect(a.hasRoot && b.hasRoot)
        #expect(a.owner == ObjectIdentifier(settings))
        #expect(a.owner == b.owner)
        #expect(a.identity != b.identity)
        #expect(b.accessibility == reduced)
        #expect(a.accent == [255, 211, 131])

        settings.surfaceStyle = .driveIn
        settings.fontDesign = .rounded
        settings.showMovieYearInLists.toggle()
        try await dataSafetyEventually("Both hosts must observe the same change in place.") {
            night.sample?.canvas == [9, 22, 50] && day.sample?.canvas == [255, 243, 214]
                && day.label == [255, 255, 255] && day.progress == [72, 85, 117]
        }
        #expect(day.sample?.accent == [21, 63, 196])
        #expect(day.sample?.accessibility == reduced)
        #expect(night.sample?.identity == a.identity)
        #expect(day.sample?.identity == b.identity)
        #expect(settings.currentPreset == nil)
        #expect(settings.colorScheme == .system)
        settings.applyPreset(.filmNoir)
        try await dataSafetyEventually("Native buttons must return with the old preset.") {
            night.label == nil && day.label == nil && night.progress == nil && day.progress == nil
        }
        #expect(settings.surfaceStyle == .standard)
        #expect(day.sample?.identity == b.identity)
        #expect(settings.defaults == nil)
    }

    @Test func standaloneHostUsesTheObservedChoiceAndItsEffectiveScheme() async throws {
        let display = DisplaySettings.transient()
        display.surfaceStyle = .driveIn
        display.colorScheme = .dark
        display.accentColor = .brown
        let probe = AppearanceHostProbe()
        let window = try probe.mount(
            AppearanceHostedPage(sink: probe)
                .environmentObject(display)
                .environment(\.colorScheme, .light)
        )
        defer { probe.close(window) }
        try await dataSafetyEventually("A standalone sheet must use its local light scheme.") {
            probe.sample?.canvas == [255, 243, 214] && probe.label == [255, 255, 255]
        }
        let initial = try #require(probe.sample)
        #expect(!initial.hasRoot)
        display.accentColor = .blue
        try await dataSafetyEventually("Manual tint change was not observed.") {
            probe.sample?.accent != initial.accent
        }
        #expect(probe.sample?.identity == initial.identity)
        #expect(display.surfaceStyle == .driveIn)
        #expect(display.colorScheme == .dark)
        #expect(display.accentColor == .blue)
        display.surfaceStyle = .redCarpet
        try await dataSafetyEventually("Standalone actions must follow the stored surface.") {
            probe.sample?.canvas == [255, 244, 236] && probe.progress == [114, 64, 81]
        }
        #expect(probe.sample?.identity == initial.identity)
    }
}
#endif
