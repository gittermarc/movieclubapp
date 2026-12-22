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
        let draft = try MovieNightPollOptionDraft(id: UUID(), day: .init(year: 2027, month: 10, day: 31),
            time: .init(hour: 2, minute: 30), isShared: false, occurrence: .last,
            zoneID: "Europe/Berlin", now: PollTestSupport.now)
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
        let spring = MovieNightPollDay(year: 2027, month: 3, day: 28)
        let autumn = MovieNightPollDay(year: 2027, month: 10, day: 31)
        let time = MovieNightPollStartTime(hour: 2, minute: 30)
        for day in [spring, autumn] {
            var draft = MovieNightPollCreateDraft()
            do {
                try draft.apply(.add(day, individual: time), now: PollTestSupport.now)
                Issue.record("Eine ungültige oder mehrdeutige Uhrzeit erfordert eine Korrektur.")
            } catch let issue as MovieNightPollDayIssue {
                #expect(issue.day == day && issue.time == time && draft.options.isEmpty)
                #expect(issue.candidates.count == (day == autumn ? 2 : 0))
                let editor = VStack {
                    MovieNightPollMinutePicker(time: .constant(time))
                    MovieNightPollTimeChoices(time: time, choose: { _ in
                        Issue.record("Die Darstellung darf keine Uhrzeit wählen.")
                    }, other: nil)
                    MovieNightPollTimeFeedback(issue: issue, zone: berlin, selection: nil,
                        choose: { _ in Issue.record("Keine automatische Wahl beim Anzeigen.") })
                }
                for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
                    display.applyPreset(preset)
                    for width in [CGFloat(288), 508, 720] {
                        measure(editor, display: display, device: berlin, width: width)
                    }
                }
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
                times: comparison.times(in: device), now: PollTestSupport.now,
                selectedOptionID: options[1].id, canSelect: true,
                choose: { _ in Issue.record("Die Darstellung darf keine Auswahl verändern.") })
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
        let row = VStack {
            Text("Startzeit · 20:00 Uhr").font(.headline)
            MovieNightPollTimeChoices(time: .standard,
                choose: { _ in Issue.record("Die Darstellung darf keine Zeit auswählen.") },
                other: { Issue.record("Kein automatisches Öffnen der Uhrzeitwahl.") })
            Text("Deine Termine").font(.headline)
            MovieNightPollOptionFieldsView(option: draft, planningTimeZoneID: "Europe/Berlin", expired: false,
                onEdit: { Issue.record("Die Darstellung hat die Eingabe geändert.") },
                onRemove: { Issue.record("Die Darstellung hat einen Termin entfernt.") })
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
