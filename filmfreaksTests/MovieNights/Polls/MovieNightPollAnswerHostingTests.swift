#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightPollAnswerHostingTests {
    @Test func expandedCardsFitAllPresetsAndGrowForNamesAndAX5() throws {
        let display = try isolatedDisplay()
        let comparison = try repeatedHour()
        let option = try #require(comparison.chronologicalOptions.first)
        let device = try #require(TimeZone(identifier: "America/New_York"))
        let time = comparison.times(in: device).label(for: option)
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            let widths: [CGFloat] = preset == .redCarpet || preset == .driveIn ? [288, 508, 720] : [288]
            for width in widths {
                var previousHeight: CGFloat = 0
                for large in [false, true] {
                    var foldedHeight: CGFloat = 0
                    for expanded in [false, true] {
                        let card = MovieNightPollAnswerCard(option: option, time: time, isPast: true,
                            selection: .maybe, showsAnswers: true, canEdit: true, comparison: comparison,
                            expanded: .constant(expanded)) { _ in Issue.record("Layout darf keine Antwort ändern.") }
                        let size = measure(card, display: display, width: width, large: large)
                        #expect(size.height >= 44 * 2)
                        if expanded {
                            #expect(size.height > foldedHeight && size.height > previousHeight)
                            previousHeight = size.height
                        } else { foldedHeight = size.height }
                    }
                }
            }
        }
        #expect(display.defaults == nil)
        #expect(comparison.counts[option.id]?.ownDecision == .no)
    }

    @Test func wideMatrixAndCompactCardsLeaveTheSameUnsavedAnswersIntact() async throws {
        try await withPlanningFixture { f in
            let display = try isolatedDisplay()
            let poll = try PollTestSupport.poll(groupID: f.group, creatorID: f.member.id)
            f.nights.pollsByGroup[f.group] = [poll]
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users, now: { PollTestSupport.now })
            let comparison = try #require(model.savedComparison)
            let first = try #require(comparison.chronologicalOptions.first)
            let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
            let times = comparison.times(in: zone)
            model.set(.no, for: first.id)
            let draft = model.answers
            let id = model.id
            for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
                display.applyPreset(preset)
                let matrix = MovieNightPollMatrix(comparison: comparison, times: times,
                    options: comparison.chronologicalOptions, now: PollTestSupport.now)
                let wide = measure(matrix, display: display, width: 720, large: false)
                #expect(wide.height >= 44)
                let cards = MovieNightPollOwnAnswersView(model: model, content: comparison.content,
                    comparison: comparison, times: times, showsAnswers: true)
                let narrow = measure(cards, display: display, width: 288, large: true)
                #expect(narrow.height > wide.height)
                let state = MovieNightPollAnswerStatus(model: model)
                #expect(state.progress == "1 von 2 beantwortet · Entwurf")
                #expect(model.id == id && model.answers == draft && model.isProtected)
                #expect(model.savedComparison?.counts[first.id]?.no == 0 && model.submission == nil)
            }
        }
    }

    private func isolatedDisplay() throws -> DisplaySettings {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return DisplaySettings.transient()
    }

    private func repeatedHour() throws -> MovieNightPollComparison {
        let command = try MovieNightPollCommand.createDatePoll(groupID: "Herbst", creatorID: PollTestSupport.creator,
            title: "Zeitwechsel", options: [.init(utcMinute: 30_415_710), .init(utcMinute: 30_415_770)],
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        let own = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID, decision: .no)
        let members = [User(id: poll.creatorID, name: "Alex"), User(id: PollTestSupport.member, name: "Alex"),
                       User(id: UUID(), name: "Langes Mitglied mit einem sehr ausführlichen Anzeigenamen")]
        return try MovieNightPollComparison(poll: poll, ballots: [own], members: members, ownID: poll.creatorID)
    }

    private func measure<Content: View>(_ page: Content, display: DisplaySettings,
                                        width: CGFloat, large: Bool) -> CGSize {
        let access = MovieDetailAccessibilitySettings(reduceMotion: true,
            reduceTransparency: large, increasedContrast: large)
        let root = page.fixedSize(horizontal: false, vertical: true)
            .movieNightPage(display).environmentObject(display)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.horizontalSizeClass, width >= 500 ? .regular : .compact)
            .environment(\.movieDetailAccessibilityOverride, access)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            .dynamicTypeSize(large ? .accessibility5 : .large)
            .fontDesign(display.preferredFontDesign)
        let host = UIHostingController(rootView: root)
        let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
        #expect(size.height.isFinite && size.height > 0 && size.height < 100_000)
        return size
    }
}
#endif
