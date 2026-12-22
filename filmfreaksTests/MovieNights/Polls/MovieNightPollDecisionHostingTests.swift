#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightPollDecisionHostingTests {
    @Test func rankingDisclosesTiesWithoutInventingAWinnerAndCountsStaySaved() throws {
        let poll = try PollTestSupport.poll()
        let members = [User(id: poll.creatorID, name: "Alex"), User(id: PollTestSupport.member, name: "Alex")]
        let open = try MovieNightPollComparison(poll: poll, ballots: [], members: members, ownID: poll.creatorID)
        let tied = try #require(open.evaluation)
        #expect(tied.options.map(\.decisionRank) == ["Rang 1 · Gleichstand", "Rang 1 · Gleichstand"])
        let yes = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID)
        let saved = try MovieNightPollComparison(poll: poll, ballots: [yes], members: members, ownID: poll.creatorID)
        let ranking = try #require(saved.evaluation)
        let first = ranking.options[0]
        let last = ranking.options[1]
        #expect(first.decisionRank == "Rang 1 · Passt am besten")
        #expect(last.decisionRank == "Rang 2")
        #expect(first.decisionValue(selected: false, past: true).contains("Inzwischen vergangen"))
        #expect(last.decisionValue(selected: true, past: false) == "Ausgewählt · Rang 2 · 0 Ja · 0 Vielleicht · 0 Nein · 2 offen")
        #expect(saved.counts[last.option.id]?.yes == 0)
    }

    @Test func selectedCardWithNamesAndConfirmationFitAllSixPresetsThroughAX5() throws {
        let display = try isolatedDisplay()
        let poll = try question()
        let members = [User(id: poll.creatorID, name: "Alex"), User(id: PollTestSupport.member, name: "Alex"),
                       User(id: UUID(), name: "Ein sehr langer Anzeigename für das gemeinsame Wochenende")]
        let yes = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID)
        let saved = try MovieNightPollComparison(poll: poll, ballots: [yes], members: members, ownID: poll.creatorID)
        let count = try #require(saved.evaluation?.options.last)
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let time = saved.times(in: zone).label(for: count.option)
        #expect(time.primary.contains("UTC+01:00") && time.secondary?.contains("30.10.2027") == true)
        let card = MovieNightPollDecisionCard(comparison: saved, count: count,
            time: time, selected: true, isPast: false, canSelect: true, expanded: .constant(true),
            choose: { Issue.record("Das Layout darf keine Auswahl auslösen.") })
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: count.option.id,
            actorID: poll.creatorID, actorName: "Alex", memberIDs: Set(members.map(\.id)),
            ballots: [yes], now: PollTestSupport.now)
        let preview = MovieNightPollDecisionPreview(plan: plan,
            times: MovieNightPollTimes(plan: plan, deviceTimeZone: zone),
            reviewing: true, complete: false, resuming: false)
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            let widths: [CGFloat] = preset == .redCarpet || preset == .driveIn ? [288, 508, 720] : [288]
            for width in widths {
                measure(card, display: display, width: width)
                measure(preview, display: display, width: width)
            }
        }
        #expect(display.defaults == nil && plan.evaluation == saved.evaluation)
        #expect(plan.resultEvent.id == poll.resultEventID && plan.resultEvent.suggestedMovie == nil)
    }

    private func isolatedDisplay() throws -> DisplaySettings {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return DisplaySettings.transient()
    }

    private func question() throws -> MovieNightPoll {
        let command = try MovieNightPollCommand.createDatePoll(groupID: "Herbst", creatorID: PollTestSupport.creator,
            title: "Ein Abend mit der ganzen Runde", note: "Bitte die zweite Uhrzeit beachten.\nPopcorn gibt es vor Ort.",
            options: [.init(utcMinute: 30_415_710), .init(utcMinute: 30_415_770)],
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        return command.targetPoll
    }

    private func measure<Content: View>(_ page: Content, display: DisplaySettings, width: CGFloat) {
        var height: CGFloat = 0
        for large in [false, true] {
            let settings = MovieDetailAccessibilitySettings(reduceMotion: true,
                reduceTransparency: large, increasedContrast: large)
            let root = page.fixedSize(horizontal: false, vertical: true)
                .movieNightPage(display).environmentObject(display)
                .environment(\.locale, Locale(identifier: "de_DE"))
                .environment(\.horizontalSizeClass, width >= 500 ? .regular : .compact)
                .environment(\.movieDetailAccessibilityOverride, settings)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                .dynamicTypeSize(large ? .accessibility5 : .large)
                .fontDesign(display.preferredFontDesign)
            let host = UIHostingController(rootView: root)
            let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
            #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
            #expect(size.height.isFinite && size.height >= 88 && size.height < 100_000)
            if large { #expect(size.height > height) }
            else { height = size.height }
        }
    }
}
#endif
