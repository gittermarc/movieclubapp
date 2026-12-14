import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningContextRowTests {
    @Test func measuredLandscapeWidthRetainsTheCalendarGesture() {
        // FIX02: 734 pt between the two 8 pt outer margins. Navigation
        // ends at y=110 and the tab bar begins at y=338.
        for direction in [LayoutDirection.leftToRight, .rightToLeft] {
            for count in [0, 12] {
                let size = measure(width: 750, direction: direction, count: count)
                #expect(abs(size.width - 750) < 1)
                #expect(size.height.isFinite && size.height >= 88)
                let space = 338 - 110 - size.height
                #expect(space > 44)
            }
        }
    }

    @Test func narrowLongNamesRetainNaturalHeightWithAndWithoutActivity() {
        for direction in [LayoutDirection.leftToRight, .rightToLeft] {
            for showsActivity in [false, true] {
                let size = measure(width: 320, direction: direction, count: 12,
                                   longNames: true, showsActivity: showsActivity)
                let wide = measure(width: 750, direction: direction, count: 12,
                                   showsActivity: showsActivity)
                #expect(size.width.isFinite && size.width <= 321)
                #expect(size.height.isFinite && size.height > wide.height)
            }
        }
    }

    @Test func withoutShellContextTheAccessoryReservesNoSpace() {
        let content = Color.clear.frame(height: 75)
            .appShellContextInset {
                MovieNightPlanningContextMenu(selection: .constant(.calendar))
            }
            .environment(\.appShellContextAction, nil)
        let host = UIHostingController(rootView: content)
        let size = host.sizeThatFits(in: CGSize(width: 320, height: 1_000))
        #expect(abs(size.height - 75) < 1)
    }

    private func measure(width: CGFloat, direction: LayoutDirection, count: Int,
                         longNames: Bool = false, showsActivity: Bool = true) -> CGSize {
        let member = User(id: UUID(uuidString: "322334E4-7671-4443-B50B-D159BEE8EC05")!,
                          name: longNames ? "Shell-Profil mit einem besonders langen Anzeigenamen" : "Shell-Profil Eins")
        let avatars = MemberAvatarImageClient(
            fileURL: { _, _ in FileManager.default.temporaryDirectory.appendingPathComponent("menu-test-avatar") },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.resourceUnavailable) })
        )
        let header = AppShellHeaderView {
            ContentContextBar(
                groupName: longNames ? "Unsere Filmgruppe mit einem besonders langen Gruppennamen" : "Shell-Gruppe A",
                totalMoviesInGroup: 3, tintColor: .blue, activeMemberDisplayName: member.name,
                activeMemberInitials: "SE", hasActiveMemberSelected: true, activeMember: member,
                activeMemberGroupId: "shell-ui-group-a", showsActivityButton: showsActivity,
                activityNewEventsCount: count, onTapGroup: {}, onTapActiveMember: {}, onTapActivity: {}
            )
            .padding(.horizontal, 8)
            .padding(.top, 2)
            .fixedSize(horizontal: false, vertical: true)
        }
        let row = AppShellContextRow(header: header,
                                     accessory: MovieNightPlanningContextMenu(selection: .constant(.calendar)))
            .padding(.bottom, 2)
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.verticalSizeClass, .compact)
            .environment(\.dynamicTypeSize, .accessibility5)
            .environment(\.layoutDirection, direction)
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: false, reduceTransparency: false
            ))
        let host = UIHostingController(rootView: row)
        return host.sizeThatFits(in: CGSize(width: width, height: 10_000))
    }
}
