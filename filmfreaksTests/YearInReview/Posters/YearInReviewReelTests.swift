#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewReelTests {
    private typealias Club = YearInReviewHistory

    @Test func theTwoPerspectivesKeepTheirOwnFilmsAndAllTwelveTimeBoundaries() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let entry = try #require(model.entryReel)
        #expect(entry.location == .entry && !entry.permitsExplicitLoad && !entry.animateFan)
        #expect(entry.films.map(\.title) == ["Brücke", "Hafen", "Flut", "Nebel", "Licht"])
        #expect(model.personalMonths.isEmpty)
        model.startStory(generation: model.generation)
        let club = try #require(model.storyPage)
        #expect(club.reel.films == entry.films && club.reel.token != entry.token)
        #expect(club.activeMemberCount == 3 && club.highlightCount == 10)
        #expect(club.reel.months == [1, 3, 8] && club.reel.leaders == [3])
        model.sendStory(.changePerspective, token: club.token)
        _ = try await model.finishedSnapshot()
        let mine = try #require(model.storyPage)
        #expect(mine.reel.films.map(\.title) == ["Brücke", "Hafen", "Flut", "Nebel"])
        #expect(mine.highlightCount == 3 && mine.activeMemberCount == 0)
        #expect(mine.reel.months == [1, 3] && mine.reel.leaders == [3])
        model.sendStory(.next, token: mine.token)
        let march = try #require(model.storyPage)
        #expect(march.reel.month == 3 && march.reel.films.map(\.day) == [2, 9, 20])
        model.sendStory(.selectMonth(8, token: march.reel.token), token: march.token)
        #expect(model.storyPage == march)
        model.sendStory(.allNumbers, token: march.token)
        let labels = model.personalMonths
        #expect(labels.map(\.id) == Array(1..<13))
        let counts: [Int?] = [1, 0, 3, 0, 0, 0, 0, 0, 0, nil, nil, nil]
        #expect(labels.map(\.count) == counts)
        #expect(labels.first { $0.phase == .current }?.id == 9)
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 1)
        #expect(probe.personal.value == 1)
        model.select(year: 2025, generation: model.generation)
        _ = try await model.finishedSnapshot()
        #expect(model.personalMonths.last?.count == 1)
        #expect(model.entryReel?.films.last?.title == "Eis")
    }

    @Test func pagesAndMonthsRejectOldTapsAndKeepTheChapterScrollPosition() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        var rows = setup.movies.movies
        for key in [UInt8(41), 42, 43, 44] {
            var film = Club.film(key, "Zugabe", Club.instant("2026-03-21T12:00:00Z"))
            film.groupId = setup.movies.currentGroupId
            rows.append(film)
        }
        setup.movies.movies = rows
        let probe = YearInReviewBuildProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let opening = try #require(model.storyPage)
        model.sendStory(.next, token: opening.token)
        let start = try #require(model.storyPage)
        #expect(start.reel.pageCount == 3 && start.reel.monthFilmCount == 7)
        #expect(start.reel.pageIndex == 0 && start.reel.films.count == 3)
        let forward = YearInReviewStoryAction.selectFilmPage(1, token: start.reel.token)
        model.sendStory(forward, token: start.token)
        let middle = try #require(model.storyPage)
        #expect(middle.token == start.token && middle.reel.token != start.reel.token)
        #expect(middle.reel.films.map(\.id) == [Club.id(41), Club.id(42), Club.id(43)])
        model.sendStory(.selectFilmPage(2, token: middle.reel.token), token: middle.token)
        let last = try #require(model.storyPage)
        #expect(last.reel.films.map(\.id) == [Club.id(44)])
        model.sendStory(.selectFilmPage(3, token: last.reel.token), token: last.token)
        model.sendStory(.selectMonth(12, token: last.reel.token), token: last.token)
        #expect(model.storyPage == last)
        model.sendStory(.selectMonth(1, token: last.reel.token), token: last.token)
        let january = try #require(model.storyPage)
        #expect(january.reel.pageIndex == 0 && january.reel.pageCount == 1)
        #expect(january.reel.films.map(\.title) == ["Brücke"])
        model.sendStory(.selectMonth(3, token: january.reel.token), token: january.token)
        let back = try #require(model.storyPage)
        #expect(back.reel.films == start.reel.films && back.reel.token != start.reel.token)
        model.sendStory(forward, token: start.token)
        #expect(model.storyPage == back)
        model.sendStory(.showChapters, token: back.token)
        let hidden = try #require(model.storyPage)
        #expect(hidden.reel.films.isEmpty && !hidden.reel.permitsExplicitLoad)
        model.sendStory(.restart, token: hidden.token)
        #expect(model.storyPage == hidden)
        model.sendStory(.hideChapters, token: hidden.token)
        let visible = try #require(model.storyPage)
        model.sendStory(.previous, token: visible.token)
        #expect(model.storyPage?.reel.animateFan == false)
        #expect(probe.indexes.value == 1 && probe.reports.value == 1)
    }
}
#endif
