import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct GroupSettingsCardLayoutTests {
    private let name = "Die Filmrunde vom westlichen Stadtrand mit Freunden aus Germering und dem gesamten Fünfseenland"
    private let members = String(repeating: "Sechs Mitglieder aus dem Filmclub für klassisches Programmkino. ", count: 4)
    private let activity = String(repeating: "Alexandra hat den gemeinsamen Abend im großen Saal des alten Kinos vorgeschlagen. ", count: 6)

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0], [DynamicTypeSize.large, .accessibility5])
    func memberAndActivityRowsFitTheirFullText(width: Double, size: DynamicTypeSize) throws {
        let resources = DataSafetyResources(component: "group-summary-layout")
        defer { try? resources.dispose() }
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        let summary = GroupSettingsMemberSummary(snapshot: snapshot(), text: members).environmentObject(users)
        let recent = GroupSettingsRecentActivity(text: activity)
        let memberSize = try RatingQualityLayoutSupport.measure(summary, width: width, size: size)
        let recentSize = try RatingQualityLayoutSupport.measure(recent, width: width, size: size)
        let memberText = try RatingQualityLayoutSupport.measure(
            Text(members).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true),
            width: width, size: size)
        let recentText = try RatingQualityLayoutSupport.measure(
            Text(activity).font(.footnote).fixedSize(horizontal: false, vertical: true), width: width, size: size)
        #expect(abs(memberSize.width - width) < 1 && abs(recentSize.width - width) < 1)
        #expect(memberSize.height.isFinite && memberSize.height >= memberText.height - 1)
        #expect(recentSize.height.isFinite && recentSize.height >= recentText.height - 1)
        if size.isAccessibilitySize {
            #expect(memberSize.height >= memberText.height + 28 - 1)
            #expect(recentSize.height > recentText.height)
        }
    }

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0])
    func bothCompleteCardsWithActionsGrowWithinTheirContainer(width: Double) throws {
        let resources = DataSafetyResources(component: "group-card-layout")
        defer { try? resources.dispose() }
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        let group = GroupDiscoveryTestFixtures.context(name: name)
        let entry = GroupDiscoveryEntry(context: group, availability: .lastKnown, problem: GroupDiscoveryTestFixtures.temporary)
        let detail = GroupDiscoveryPresentation.detail(for: entry)
        let badge = GroupDiscoveryPresentation.badge(for: entry)
        let hero = GroupSettingsHeroCardView(currentGroupName: group.name, activeGroupBadgeText: badge,
            detailText: detail, summaryText: GroupSettingsPresentation.activeGroupSummary(
                memberCount: 6, watchedCount: 1_234, backlogCount: 567),
            snapshot: snapshot(), canShareActiveGroup: false, canSwitchToLocalGroup: true,
            isPerformingGroupAction: false, onShareActiveGroup: {}, onSwitchToLocalGroup: {})
            .environmentObject(users)
        let other = GroupSettingsGroupCardView(title: group.name,
            subtitle: GroupSettingsPresentation.groupKindText(for: group), detailText: detail, badgeText: badge,
            isActive: false, isPerformingGroupAction: false, primaryActionTitle: "Wechseln",
            primaryActionSystemImage: "arrow.triangle.2.circlepath", onPrimaryAction: {}, onShareAction: {},
            destructiveActionTitle: "Gruppe löschen", destructiveActionSystemImage: "trash", onDestructiveAction: {},
            areCloudActionsAvailable: false, accessibilityGroupID: group.id)
        try checkCard(hero, width: width)
        try checkCard(other, width: width)
    }

    @Test func spokenAvatarSummaryIncludesTheVisibleNamesAndTheRemainingCount() {
        let card = snapshot()
        let stack = GroupSettingsMemberAvatarStackView(members: card.members, hiddenMemberCount: card.hiddenMemberCount)
        #expect(stack.accessibilityLabel == "Mitglieder: Alexandra, Theo, Charlie, Kim und 2 weitere")
    }

    private func checkCard<Card: View>(_ card: Card, width: Double) throws {
        let regular = try RatingQualityLayoutSupport.measure(card, width: width)
        let largest = try RatingQualityLayoutSupport.measure(card, width: width, size: .accessibility5)
        let opaque = try RatingQualityLayoutSupport.measure(card, width: width, size: .accessibility5, opaque: true)
        #expect(abs(regular.width - width) < 1 && abs(largest.width - width) < 1)
        #expect(regular.height > 44 && regular.height.isFinite)
        #expect(largest.height > regular.height && largest.height.isFinite)
        #expect(abs(opaque.width - largest.width) < 1 && abs(opaque.height - largest.height) < 1)
    }

    private func snapshot() -> GroupSettingsActiveCardSnapshot {
        let previews = ["Alexandra", "Theo", "Charlie", "Kim"].map {
            GroupSettingsActiveCardSnapshot.MemberPreview(id: UUID(), name: $0)
        }
        return GroupSettingsActiveCardSnapshot(members: previews, hiddenMemberCount: 2,
            memberSummaryText: members, recentActivityText: activity,
            backgroundPosterURL: ImageArtworkTestSupport.url, backgroundSystemImage: "film")
    }
}
