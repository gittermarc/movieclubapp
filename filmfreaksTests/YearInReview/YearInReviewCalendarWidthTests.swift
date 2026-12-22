#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewCalendarWidthTests {
    private typealias History = YearInReviewHistory
    private typealias Part = YearInReviewLayoutPart

    @Test(arguments: [280, 320, 402, 430, 768])
    func allMonthsStayInTheSameColumn(width: Int) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.now = History.instant("2026-12-31T12:00:00Z")
        setup.users.selectedUser = History.a
        let group = setup.movies.currentGroupId
        setup.movies.movies = (1..<13).map { month -> Movie in
            let day = History.instant(String(format: "2026-%02d-12T12:00:00Z", month))
            let row = History.row(UInt8(100 + month), History.a, 8)
            var film = History.film(UInt8(70 + month), "Kinotag", day, [row])
            film.groupId = group
            return film
        }
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        for perspective in [YearInReviewPerspective.club, .personal] {
            if perspective == .personal { try await model.openPersonalYear() }
            model.startStory(generation: model.generation)
            let opening = try #require(model.storyPage)
            try #require(opening.scene == .opening && opening.perspective == perspective)
            model.sendStory(.next, token: opening.token)
            for text in [DynamicTypeSize.large, .accessibility5] {
                try await compareMonths(model, in: window, width: width, text: text)
            }
            let last = try #require(model.storyPage)
            model.sendStory(.close, token: last.token)
            try #require(model.storyPage == nil)
        }
        #expect(window.verifiedLayoutCount == 48)
    }

    private func compareMonths(_ model: YearInReviewModel, in window: YearInReviewHostingWindow,
                               width: Int, text: DynamicTypeSize) async throws {
        var may: [Part: CGRect] = [:]
        let months = Array(1..<13)
        let buttons = months.map { Part.storyMonth($0) }
        let stable: [Part] = [.storyScene(.calendar), .storyClose, .storyNext] + buttons
        for month in [5, 6, 2, 10, 12, 9, 1, 3, 4, 7, 8, 11] {
            let prior = try #require(model.storyPage)
            try #require(prior.scene == .calendar && prior.reel.months == months)
            model.sendStory(.selectMonth(month, token: prior.reel.token), token: prior.token)
            let page = try #require(model.storyPage)
            try #require(page.reel.month == month && page.reel.films.first?.month == month)
            let frames = try await window.calendarFrames(for: page, text: text)
            let label = "\(page.perspective) · \(width) pt · \(text) · Monat \(month)"
            let viewport = try #require(frames[.viewport])
            let size = YearInReviewStorySize(viewport: viewport.size, textSize: text)
            let stage = try #require(frames[.storyScene(.calendar)])
            let heading = try #require(frames[.storyMonthName])
            #expect(abs(viewport.width - CGFloat(width)) <= 1, "\(label)")
            #expect(abs(stage.width - size.artWidth) <= 1, "\(label)")
            #expect(heading.width > 0 && heading.width <= stage.width * 0.92 + 1, "\(label)")
            #expect(abs(heading.midX - stage.midX) <= 1, "\(label)")
            if month == 5 { may = frames }
            for part in stable {
                let current = try #require(frames[part])
                let reference = try #require(may[part])
                #expect(abs(current.minX - reference.minX) <= 1, "\(label) · \(part) links")
                #expect(abs(current.maxX - reference.maxX) <= 1, "\(label) · \(part) rechts")
            }
            for part in buttons + [.storyFilm(0), .storyMonthName] {
                let frame = try #require(frames[part])
                #expect(frame.minX >= stage.minX - 1 && frame.maxX <= stage.maxX + 1, "\(label) · \(part)")
            }
            for part in [Part.page, .storyScene(.calendar), .storyClose, .storyNext] {
                let frame = try #require(frames[part])
                #expect(frame.minX >= viewport.minX - 1 && frame.maxX <= viewport.maxX + 1, "\(label) · \(part)")
            }
        }
    }
}
#endif
