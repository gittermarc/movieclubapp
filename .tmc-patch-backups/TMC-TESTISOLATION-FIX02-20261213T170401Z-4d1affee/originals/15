import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeDashboardLayoutTests {
    @Test(arguments: ["full", "no-night", "no-film", "missing-image", "no-profile", "no-members",
                      "members-unavailable", "empty", "no-open-tasks", "unavailable", "suggested",
                      "loading", "error", "undated", "goal-invalid"])
    func completeDashboardAndFallbacksHaveFiniteNaturalHeights(scenario: String) {
        let snapshot = ClubHomeDashboardTestData.snapshot(scenario)
        let view = ClubHomeDashboardView(snapshot: snapshot, onMembers: {})
        for width in [CGFloat(300), 1_040] {
            let value = height(view, width: width)
            #expect(value.isFinite && value > 0)
        }
    }

    @Test func largeTypeAndLongErrorCopyCanGrowAndTheStyleDoesNotRemoveInformation() {
        let view = ClubHomeDashboardView(snapshot: ClubHomeDashboardTestData.snapshot(), onMembers: {})
        let normal = height(view, width: 1_040)
        let accessible = height(view, width: 1_040, textSize: .accessibility3)
        #expect(accessible > normal)
        #expect(accessible.isFinite)
        let brief = ClubHomeStatusView(title: "Aktualisierung nicht vollständig", message: "Ein Fehler.")
        let complete = ClubHomeStatusView(title: "Aktualisierung nicht vollständig",
            message: ClubHomeDashboardTestData.longError)
        #expect(height(complete, width: 300) > height(brief, width: 300))
        #expect(height(complete, width: 300, textSize: .accessibility3) > height(complete, width: 300))
    }

    @Test func semanticDarkOpaqueAndIncreasedContrastSurfacesDoNotChangeCardGeometry() {
        let view = ClubHomeDashboardView(snapshot: ClubHomeDashboardTestData.snapshot(), onMembers: {})
        let ordinary = height(view, width: 1_040)
        let adapted = height(view, width: 1_040, opaque: true)
        #expect(abs(ordinary - adapted) < 1)
        let plain = height(view, width: 1_040, plain: true)
        #expect(plain.isFinite && plain > 0)
        let notice = ClubHomeRefreshNotice()
        let oldStatus = ClubHomeStatusView(title: "Club wird aktualisiert",
            message: "Verfügbare Inhalte bleiben darunter erreichbar.", isLoading: true)
        #expect(height(notice, width: 340, opaque: true) < height(oldStatus, width: 340))
    }

    private func height<V: View>(_ view: V, width: CGFloat, textSize: DynamicTypeSize = .large,
                                 opaque: Bool = false, plain: Bool = false) -> CGFloat {
        let suite = "club-dashboard-layout-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let display = DisplaySettings(defaults: defaults)
        if plain { display.cardStyle = .plain; display.cornerStyle = .square }
        let root = ImageArtworkTestSupport.directory()
        let avatars = MemberAvatarImageClient(fileURL: { id, _ in root.appendingPathComponent(id.uuidString) },
            cache: MemberAvatarImageCache(read: { _ in ImageArtworkTestSupport.png }))
        let host = UIHostingController(rootView: view
            .environmentObject(display)
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.colorScheme, opaque ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: opaque, reduceTransparency: opaque, increasedContrast: opaque))
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, target in
                .bitmap(try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png,
                    target: target ?? ImageArtworkTestSupport.target))
            })))
        return host.sizeThatFits(in: CGSize(width: width, height: 50_000)).height
    }
}
