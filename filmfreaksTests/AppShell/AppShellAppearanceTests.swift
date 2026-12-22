#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct AppShellAppearanceTests {
    @Test func sharedBarInksStayReadableAndManualAccentsKeepNativeShellSurfaces() throws {
        let display = DisplaySettings.transient()
        for choice in [DisplaySettings.AccentColorPreference.champagne, .cobalt, .yellow] {
            display.accentColor = choice
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high, opaque: high)
                    let standard = context.resolve(.standard, display, accent: .currentSetting)
                    #expect(standard.shellSurface == nil)
                    for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
                        let palette = context.resolve(style, display, accent: .currentSetting)
                        let surface = try #require(palette.shellSurface)
                        for fill in [surface.header, surface.card, surface.softAccent, surface.inset] {
                            let background = context.sample(fill)
                            #expect(background.opacity == 1)
                            for ink in [surface.text, surface.metadata, surface.accent] {
                                #expect(context.sample(ink).ratio(over: background) >= 4.5)
                            }
                            #expect(context.sample(surface.controlOutline).ratio(over: background) >= 3)
                        }
                    }
                }
            }
        }
    }

    @Test func contextDecorationDoesNotDisplaceNamesOrActivity() {
        let display = DisplaySettings.transient()
        for size in [DynamicTypeSize.large, .accessibility3] {
            for width in [CGFloat(280), 680] {
                display.surfaceStyle = .standard
                let baseline = measure(display, width: width, size: size)
                for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
                    display.surfaceStyle = style
                    let value = measure(display, width: width, size: size)
                    #expect(value.width <= width + 1)
                    #expect(value.height >= 44)
                    #expect(abs(value.height - baseline.height) < 1)
                }
            }
        }
    }

    @Test func changingOnlyTheSurfaceKeepsTheActiveTabMemberTaskAndBoundary() async throws {
        let fixture = try ClubHomeFocusStoreFixture()
        defer { fixture.cleanup() }
        try await fixture.prepare()
        let original = try #require(fixture.home.snapshot?.context)
        let member = try #require(fixture.users.selectedUser?.id)
        let navigation = AppShellState()
        navigation.activate(context: original.writeContext)
        navigation.selectedTab = .stats
        let trace = AppShellAppearanceTrace()
        let probe = AppearanceHostProbe()
        let window = try probe.mount(
            AppShellAppearanceHost(fixture: fixture, navigation: navigation, trace: trace)
        )
        defer { probe.close(window) }
        try await dataSafetyEventually("Der aktive Tab muss vollständig geladen sein.") {
            trace.style == .standard && trace.starts == 1
        }
        let identity = try #require(trace.identity)
        let boundaries = fixture.boundary.intervals
        let revision = fixture.activity.revision
        for style in [AppearanceSurfaceStyle.redCarpet, .driveIn, .standard] {
            fixture.settings.surfaceStyle = style
            try await dataSafetyEventually("Die geöffnete Ansicht muss die neue Fläche erhalten.") {
                trace.style == style
            }
            #expect(trace.starts == 1 && trace.identity == identity)
            #expect(trace.actions == 0)
            #expect(navigation.selectedTab == .stats)
            #expect(navigation.context == original.writeContext)
            #expect(fixture.home.snapshot?.context == original)
            #expect(fixture.users.selectedUser?.id == member)
            #expect(fixture.activity.revision == revision)
            #expect(fixture.boundary.intervals == boundaries && fixture.boundary.pendingCount == 1)
        }
    }

    private func measure(_ display: DisplaySettings, width: CGFloat, size: DynamicTypeSize) -> CGSize {
        let row = AppShellHeaderView {
            ContentContextBar(
                groupName: "Unsere Filmgruppe mit einem langen Namen", totalMoviesInGroup: 3,
                tintColor: display.tintColor, activeMemberDisplayName: "Profil mit langem Namen",
                activeMemberInitials: "PN", hasActiveMemberSelected: true, activeMember: nil,
                activeMemberGroupId: nil, showsActivityButton: true, activityNewEventsCount: 12,
                onTapGroup: {}, onTapActiveMember: {}, onTapActivity: {}
            )
        }
        .environmentObject(display)
        .dynamicTypeSize(size)
        .fixedSize(horizontal: false, vertical: true)
        return UIHostingController(rootView: row).sizeThatFits(in: CGSize(width: width, height: 10_000))
    }
}
#endif
