#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightPollTimeHostingTests {
    @Test func repeatedTimeWithTravelPreviewFitsAllPresetsAndGrowsAtAX5() throws {
        let display = try isolatedDisplay()
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let draft = MovieNightPollOptionDraft(dateText: "31.10.2027", timeText: "02:30", occurrence: .last)
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            let widths: [CGFloat] = preset == .redCarpet || preset == .driveIn ? [288, 508, 720] : [288]
            for width in widths {
                check(draft, display: display, device: newYork, width: width)
            }
        }
        #expect(display.defaults == nil)
    }

    @Test func springCorrectionAndUnansweredAutumnChoiceFitInNarrowAndWideLayouts() throws {
        let display = try isolatedDisplay()
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let spring = MovieNightPollOptionDraft(dateText: "28.03.2027", timeText: "02:30")
        let autumn = MovieNightPollOptionDraft(dateText: "31.10.2027", timeText: "02:30")
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for width in [CGFloat(288), 720] {
                check(spring, display: display, device: berlin, width: width)
                check(autumn, display: display, device: berlin, width: width)
            }
        }
    }

    @Test func comparisonAndFrozenResultFitChangingWindowWidthsWithTravelAndBothOffsets() throws {
        let display = try isolatedDisplay()
        let device = try #require(TimeZone(identifier: "America/New_York"))
        let creator = PollTestSupport.creator
        let options = [MovieNightPollDateOption(utcMinute: 30_415_710),
                       MovieNightPollDateOption(utcMinute: 30_415_770)]
        let command = try MovieNightPollCommand.createDatePoll(groupID: "Zeit", creatorID: creator,
            title: "Zeitumstellung", options: options, planningTimeZoneID: "Europe/Berlin",
            now: PollTestSupport.now)
        let poll = command.targetPoll
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: options[1].id,
            actorID: creator, actorName: "Marc", memberIDs: [creator], ballots: [], now: PollTestSupport.now)
        let comparison = try MovieNightPollComparison(poll: poll, ballots: [],
            members: [User(id: creator, name: "Marc")], ownID: creator)
        let page = VStack {
            MovieNightPollComparisonView(comparison: comparison,
                times: comparison.times(in: device), now: PollTestSupport.now)
            MovieNightPollFrozenResultView(plan: plan, isResolved: true, canOpen: false,
                onOpen: { Issue.record("Die Darstellung darf kein Ziel öffnen.") })
        }
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for width in [CGFloat(288), 508, 720] {
                measure(page, display: display, device: device, width: width)
            }
        }
    }

    private func isolatedDisplay() throws -> DisplaySettings {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return DisplaySettings.transient()
    }

    private func check(_ draft: MovieNightPollOptionDraft, display: DisplaySettings,
                       device: TimeZone, width: CGFloat) {
        let input = Binding<MovieNightPollOptionDraft>(get: { draft }, set: { _ in
            Issue.record("Die Darstellung hat die Eingabe geändert.")
        })
        let row = MovieNightPollOptionFieldsView(option: input, number: 2,
            planningTimeZoneID: "Europe/Berlin", canRemove: true) {
                Issue.record("Die Darstellung hat einen Termin entfernt.")
            }
        measure(row, display: display, device: device, width: width)
    }

    private func measure<Content: View>(_ page: Content, display: DisplaySettings,
                                        device: TimeZone, width: CGFloat) {
        var normalHeight: CGFloat = 0
        for large in [false, true] {
            let access = MovieDetailAccessibilitySettings(reduceMotion: true,
                reduceTransparency: large, increasedContrast: large)
            let host = UIHostingController(rootView: page.movieNightPage(display)
                .environmentObject(display)
                .environment(\.locale, Locale(identifier: "de_DE"))
                .environment(\.timeZone, device)
                .environment(\.horizontalSizeClass, width >= 500 ? .regular : .compact)
                .environment(\.verticalSizeClass, .regular)
                .environment(\.movieDetailAccessibilityOverride, access)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                .dynamicTypeSize(large ? .accessibility5 : .large)
                .fontDesign(display.preferredFontDesign))
            let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
            #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
            #expect(size.height.isFinite && size.height >= 3 * 44 && size.height < 100_000)
            if large { #expect(size.height > normalHeight) }
            else { normalHeight = size.height }
        }
    }
}
#endif
