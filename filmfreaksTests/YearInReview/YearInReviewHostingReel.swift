#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewHostingStory {
    /// Full report, initial invitation, work in progress, retry and all three
    /// pages of a busy month. State injection cannot invoke a live client.
    func checkPosterAndCalendarLayouts() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = YearInReviewHistory.a
        extendMarch(in: setup)
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let club = try await model.finishedSnapshot()
        try #require(club.report.totals.filmCount == 9)
        try await checkEntry(model, filmCount: 5)
        model.startStory(generation: model.generation)
        let opening = try #require(model.storyPage)
        try #require(opening.scene == .opening && opening.canChangePerspective)
        try #require(opening.scenes == [.opening, .calendar, .quiz, .genres, .award, .finale])
        for state in [YearInReviewPosterProbe.available, .loading, .failed] {
            try await checkScene(opening, model: model, probe: state)
        }
        model.sendStory(.next, token: opening.token)
        try await checkCalendarPages(model)
        let mine = try await model.openPersonalYear()
        try #require(mine.report.filmCount == 4)
        try await checkEntry(model, filmCount: 4)
    }

    private func checkCalendarPages(_ model: YearInReviewModel) async throws {
        let months = [1, 3, 8]
        let probes: [YearInReviewPosterProbe] = [.available, .loading, .failed]
        let expectedIDs: [[UInt8]] = [[12, 13, 14], [80, 81, 82], [83]]
        for (index, state) in probes.enumerated() {
            let page = try #require(model.storyPage)
            try #require(page.scene == .calendar && page.reel.leaders == [3])
            let visible = page.reel.films.map(\.id)
            let ordered = expectedIDs[index].map { YearInReviewHistory.id($0) }
            #expect(visible == ordered)
            let expected = YearInReviewHostingMonth(months: months, month: 3, count: 7, index: index)
            try await checkScene(page, model: model, calendar: expected, probe: state)
            if index < 2 {
                model.sendStory(.selectFilmPage(index + 1, token: page.reel.token), token: page.token)
            } else {
                model.sendStory(.selectMonth(1, token: page.reel.token), token: page.token)
            }
        }
        let january = try #require(model.storyPage)
        try #require(january.scene == .calendar && january.reel.leaders == [3])
        try await checkScene(january, model: model, calendar: .init(months: months, month: 1, count: 1))
        model.sendStory(.close, token: january.token)
        try #require(model.storyPage == nil)
    }

    private func checkEntry(_ model: YearInReviewModel, filmCount: Int) async throws {
        let reel = try #require(model.entryReel)
        try #require(reel.films.count == filmCount && model.profile != nil)
        let months = model.personalMonths
        var texts: [YearInReviewLayoutPart] = [.profile, .films, .storyMontage, .selected, .previous,
                                                .filmChange, .averageChange]
        if model.perspective == .personal {
            let counts: [Int?] = [1, 0, 3, 0, 0, 0, 0, 0, 0, nil, nil, nil]
            let actualIDs = months.map(\.id)
            let actualCounts = months.map(\.count)
            #expect(actualIDs == Array(1..<13))
            #expect(actualCounts == counts)
            texts += (1..<13).map { YearInReviewLayoutPart.personalMonth($0) }
        } else {
            #expect(months.isEmpty)
        }
        let name = "Einstieg · \(model.perspective) · \(filmCount) Motive"
        try await window.check(name, actions: [.year, .club, .personal, .openCard, .storyStart, .storyNumbers],
                               texts: texts, initialAtStandardSize: [.year, .profile, .films]) {
            YearInReviewContentView(phase: model.visiblePhase, onSelect: { _ in }, onRetry: {}, profile: model.profile,
                                    personal: model.personal, isPersonalRequested: model.perspective == .personal,
                                    onPerspective: { _ in }, onOpenCard: {}, onStartStory: {}, onShowNumbers: {})
                .environment(\.yearInReviewEntryReel, reel)
                .environment(\.yearInReviewPersonalMonths, months)
                .environment(\.yearInReviewPosterProbe, YearInReviewPosterProbe.available)
        }
    }

    /// Keep the shared September history intact. Only the test-owned store
    /// gains four extra films, including a duplicate title and a long title.
    private func extendMarch(in setup: YearInReviewModelSetup) {
        let titles = ["Nebel", "Kino im Regen", "Die letzte Vorstellung vor dem nächsten Morgengrauen", "Abendrot"]
        let day = YearInReviewHistory.instant("2026-03-20T12:00:00Z")
        var watched = setup.movies.movies
        for (offset, title) in titles.enumerated() {
            var movie = YearInReviewHistory.film(UInt8(80 + offset), title, day)
            movie.groupId = setup.movies.currentGroupId
            watched.append(movie)
        }
        setup.movies.movies = watched
    }
}
#endif
