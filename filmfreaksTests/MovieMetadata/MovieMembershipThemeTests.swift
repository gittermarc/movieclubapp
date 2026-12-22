import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieMembershipThemeTests {
    private let states: [MovieMetadataMembershipState] = [.current, .watched, .backlog, .missing]

    @Test func statesRemainDistinctWithoutColorAndSearchKeepsItsOwnActions() {
        #expect(states.map(\.title) == ["Aktueller Film", "Gesehen", "Im Backlog", "Fehlt noch"])
        #expect(Set(states.map(\.systemImage)).count == states.count)
        #expect(states.map(\.isKnownListMember) == [true, true, true, false])
        for watched in [false, true] {
            for backlog in [false, true] {
                let search = MovieSearchMembershipState(isInWatched: watched, isInBacklog: backlog)
                #expect(search.isKnown == (search.badgeState != nil))
                if watched {
                    #expect(search.badgeState == .watched)
                } else if backlog {
                    #expect(search.badgeState == .backlog)
                } else {
                    #expect(search.badgeState == nil)
                }
            }
        }
    }

    @Test func currentMovieUsesTheCompletePrimaryPair() throws {
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let context = AppearanceTestContext(try #require(display.preferredColorScheme))
            let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
            let action = try #require(palette.primaryAction)
            let current = palette.membershipColors(for: .current, in: context.environment)
            #expect(current.fill == action.fill && current.foreground == action.foreground)
            let fill = context.sample(current.fill)
            let ink = context.sample(current.foreground)
            if preset == .redCarpet {
                #expect(fill.matches(0xFFD383) && ink.matches(0x1B0B14))
                #expect(ink.ratio(over: fill) > 13.4)
            } else {
                #expect(fill.matches(0x153FC4) && ink.matches(0xFFFFFF))
                #expect(ink.ratio(over: fill) > 8.2)
            }
        }
    }

    @Test func opaquePairsRemainLegibleOnLightAndDarkArtworkWithManualTints() {
        let display = DisplaySettings.transient()
        for scheme in [ColorScheme.light, .dark] {
            for high in [false, true] {
                let context = AppearanceTestContext(scheme, high: high, opaque: high)
                for style in [AppearanceSurfaceStyle.redCarpet, .driveIn, .standard] {
                    for accent in DisplaySettings.AccentColorPreference.allCases {
                        display.accentColor = accent
                        let palette = context.resolve(style, display, accent: .currentSetting)
                        for state in states {
                            let colors = palette.membershipColors(for: state, in: context.environment)
                            let fill = context.sample(colors.fill)
                            let ink = context.sample(colors.foreground)
                            // Full opacity makes the ratio independent of the pixel beneath the badge.
                            #expect(fill.opacity == 1)
                            #expect(ink.ratio(over: fill) >= 4.5)
                        }
                    }
                }
            }
        }
    }

    #if DEBUG && targetEnvironment(simulator)
    @Test func narrowBadgesGrowForLongTranslationsAtLargestTextSize() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing && runtime.requiresIsolation && !runtime.allowsLiveServices)
        let display = DisplaySettings.transient()
        let long = "Dieser Film ist bereits in der gemeinsamen Sammlung der gesehenen Filme enthalten"
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let scheme = try #require(display.preferredColorScheme)
            for width in [CGFloat(96), 148] {
                for state in states {
                    let short = measure(state, title: nil, display: display, scheme: scheme, width: width)
                    let expanded = measure(state, title: long, display: display, scheme: scheme, width: width)
                    #expect(short.width > 0 && short.width <= width + 1)
                    #expect(expanded.width > 0 && expanded.width <= width + 1)
                    #expect(expanded.height > short.height && expanded.height < 20_000)
                }
            }
        }
    }

    private func measure(_ state: MovieMetadataMembershipState, title: String?, display: DisplaySettings,
                         scheme: ColorScheme, width: CGFloat) -> CGSize {
        let badge = MovieMembershipBadgeView(state: state, title: title)
            .environmentObject(display)
            .environment(\.colorScheme, scheme)
            .environment(\.dynamicTypeSize, .accessibility5)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
            .background(scheme == .dark ? Color.white : Color.black)
        return UIHostingController(rootView: badge).sizeThatFits(in: CGSize(width: width, height: 20_000))
    }
    #endif
}
