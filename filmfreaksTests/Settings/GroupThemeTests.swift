#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct GroupThemeTests {
    private let longName = "Filmfreunde aus der ersten Reihe des alten Lichtspielhauses in Germering und Umgebung"

    @Test func activeCardSelectionAndInitialsKeepTheirContrast() {
        let display = DisplaySettings.transient()
        let standard = GroupCardColors(theme: MovieDetailColors(palette: nil, plain: false), highlighted: true)
        #expect(standard.surface == Color(.secondarySystemBackground) && standard.outline == nil)
        #expect(MemberAvatarInitials.text(for: "Alexandra Meyer") == "AM")
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high, opaque: high)
                    let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                    let colors = MovieDetailColors(palette: palette, plain: display.cardStyle == .plain)
                    let active = GroupCardColors(theme: colors, highlighted: true)
                    let other = GroupCardColors(theme: colors, highlighted: false)
                    #expect(active.surface == palette.card && active.trailingOpacity >= 0.9)
                    #expect(other.surface == (colors.plain ? palette.canvas : palette.card))
                    for base in [active.surface, other.surface, palette.softAccent] {
                        let paper = context.sample(base)
                        #expect(paper.opacity == 1)
                        #expect(context.sample(colors.metadata).ratio(over: paper) >= 4.5)
                        #expect(context.sample(palette.accent).ratio(over: paper) >= 4.5)
                    }
                    let ink = context.sample(palette.selection.foreground)
                    #expect(ink.ratio(over: context.sample(palette.selection.fill)) >= 4.5)
                }
            }
        }
    }

    @Test func longUnavailableGroupAndSelectedProfileGrowAtMaximumText() throws {
        let entry = GroupDiscoveryEntry(context: GroupDiscoveryTestFixtures.context(name: longName),
            availability: .unavailable, problem: GroupDiscoveryTestFixtures.denied)
        let badge = GroupDiscoveryPresentation.badge(for: entry)
        #expect(badge == "Nicht verfügbar")
        for preset in [DisplaySettings.AppearancePreset.filmNoir, .redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let content = VStack(alignment: .leading) {
                GroupSettingsGroupCardView(title: entry.context.name, subtitle: "Eigene Gruppe",
                    detailText: GroupDiscoveryPresentation.detail(for: entry), badgeText: badge,
                    isActive: false, isPerformingGroupAction: false, primaryActionTitle: "Wechseln",
                    primaryActionSystemImage: "arrow.triangle.2.circlepath",
                    onPrimaryAction: { Issue.record("Unerwarteter Gruppenwechsel") },
                    onShareAction: { Issue.record("Unerwartete Freigabe") },
                    destructiveActionTitle: nil, destructiveActionSystemImage: nil, onDestructiveAction: nil,
                    areCloudActionsAvailable: false, accessibilityGroupID: entry.context.id)
                MemberSelectionRow(member: User(name: longName), groupID: nil, selected: true)
            }
            .movieClubAppearance(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            for width in [280.0, 320.0] {
                let regular = try RatingQualityLayoutSupport.measure(content, width: width)
                let large = try RatingQualityLayoutSupport.measure(content, width: width, size: .accessibility5, opaque: true)
                #expect(regular.width <= width + 1 && large.width <= width + 1)
                #expect(regular.height > 100 && large.height.isFinite && large.height > regular.height)
            }
        }
    }

    @Test func mountedGroupOverviewKeepsItsAccessAndDoesNotRepeatDiscovery() async throws {
        let fixture = try RatingContinuationTestFixture(useCloud: false)
        defer { fixture.dispose() }
        let defaults = fixture.resources.defaults
        let center = NotificationCenter()
        let reader = GroupDiscoveryTestReader()
        let known = GroupDiscoveryTestFixtures.context(name: longName)
        let shared = GroupDiscoveryTestFixtures.context(id: "22222222-2222-4222-8222-222222222222", scope: .shared)
        GroupDiscoveryTestFixtures.cache(known, in: defaults, center: center)
        reader.ownedFailure = GroupDiscoveryTestFixtures.temporary
        reader.add(shared)
        let groups = CloudKitGroupStore(reader: reader, defaults: defaults, notificationCenter: center)
        let root = fixture.resources.rootURL
        let nights = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: root.appendingPathComponent("nights")),
            defaults: defaults)
        await nights.initialLoadTask?.value
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let context = fixture.movies.ratingWriteContext
        let probe = AppearanceHostProbe()
        let calls = TestEventCounter()
        let refresh: AppRefreshAction = { reason, source in
            calls.increment()
            #expect(reason == .groupsVisible && source == context)
            let discovery = await groups.refresh()
            return AppRefreshResult(context: source, status: .succeeded, discovery: discovery)
        }
        let avatars = MemberAvatarImageClient(fileURL: { id, _ in root.appendingPathComponent(id.uuidString) },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.cancelled) }))
        let page = NavigationStack { GroupSettingsView() }
            .background { AppearanceHostedPage(sink: probe).hidden() }
            .environmentObject(fixture.users)
            .environmentObject(fixture.movies)
            .environmentObject(groups)
            .environmentObject(nights)
            .environment(\.appRefreshAction, refresh)
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.cancelled) }))
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 720))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("Die lokale Teilprüfung muss zuerst abgeschlossen sein.") {
            groups.discovery.phase == .partial && probe.sample?.canvas == [27, 11, 20]
        }
        let initial = groups.discovery
        let identity = try #require(probe.sample?.identity)
        #expect(initial.entry(for: known.id)?.availability == .lastKnown)
        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            display.surfaceStyle = style
            let expected = style == .driveIn ? [9, 22, 50] : [27, 11, 20]
            try await dataSafetyEventually("Die geöffnete Gruppenansicht muss die neue Fläche übernehmen.") {
                probe.sample?.canvas == expected
            }
            #expect(probe.sample?.identity == identity && groups.discovery == initial)
            #expect(calls.value == 1 && reader.accountsEntered.value == 1 && reader.rootsEntered.value == 1)
            #expect(!groups.canUseCloudActions(for: known) && groups.canUseCloudActions(for: shared))
            #expect(fixture.movies.ratingWriteContext == context && fixture.users.selectedUser?.id == fixture.member.id)
        }
    }
}
#endif
