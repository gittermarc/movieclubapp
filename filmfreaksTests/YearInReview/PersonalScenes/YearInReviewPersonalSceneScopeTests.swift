import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalSceneScopeTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewPersonalSceneFixture
    private typealias Scenes = YearInReviewPersonalScenes

    @Test func eachChapterReleasesOnlyItsOwnEvidence() async throws {
        let fixture = try await Fixture()
        let scenes = fixture.scenes
        let memory = try #require(scenes.visible(in: .memory))
        let twin = try #require(scenes.visible(in: .twin))
        let award = try #require(scenes.visible(in: .personalAward))
        #expect(memory.gaps == scenes.gaps && memory.awards.isEmpty && memory.twins.isEmpty)
        #expect(twin.twins == scenes.twins && twin.gaps.isEmpty && twin.awards.isEmpty)
        #expect(award.awards == scenes.awards && award.gaps.isEmpty && award.twins.isEmpty)
        #expect(memory.awardCount + memory.twinCount + twin.gapCount + twin.awardCount == 0)
        #expect(award.gapCount == 0 && award.twinCount == 0)
        for scene in [YearInReviewStoryScene.opening, .calendar, .quiz, .genres, .award, .finale] {
            #expect(scenes.visible(in: scene) == nil)
        }
    }

    @Test func noContributionsOrTextOnlyStillProduceAnEmptyProjection() async throws {
        let empty = try await Fixture([Club.watched[4]])
        let text = try await Fixture([Club.watched[3]])
        #expect(empty.snapshot.report.filmCount == 0)
        #expect(text.snapshot.report.filmCount == 1)
        #expect(empty.scenes == text.scenes)
        #expect(text.scenes.gapCount == 0 && text.scenes.awardCount == 0 && text.scenes.twinCount == 0)
        #expect(text.scenes.visible(in: .memory) == nil)
        #expect(text.scenes.visible(in: .personalAward) == nil)
    }

    @Test func oneScoredFilmHasOnlyAnAwardEvenWhenOthersGaveDifferentValues() async throws {
        let data = try await Fixture([Club.watched[1], Club.watched[3]])
        #expect(data.snapshot.report.numericCount == 1 && data.snapshot.report.largestGap.count == 1)
        #expect(data.scenes.gaps.isEmpty && data.scenes.twins.isEmpty)
        #expect(data.scenes.gapCount == 0 && data.scenes.awardCount == 1)
        #expect(data.scenes.awards.first?.film.title == "Hafen")
        #expect(data.scenes.choices(solutionIndex: 0).isEmpty)
    }

    @Test func ambiguousLegacyRatingsAndForeignFilmsCannotSupplyMotifs() async throws {
        let namesake = User(id: Club.id(6), name: " A ")
        let legacy = Club.film(30, "Alt", Club.now, [Club.row(90, nil, 10, name: "A")])
        var foreign = Club.film(31, "Andere Gruppe", Club.now, [Club.row(91, Club.a, 10)])
        foreign.groupId = "other"
        let fixture = try await Fixture(Club.watched + [legacy, foreign], members: Club.members + [namesake])
        #expect(fixture.snapshot.report.filmCount == 4)
        #expect(fixture.scenes.awards.map(\.film.title) == ["Flut"])
        #expect(fixture.scenes.gaps.map(\.film.title) == ["Hafen"])
    }

    @Test func anotherScopeRevisionDayOrYearCannotPublishOldEvidence() async throws {
        let fixture = try await Fixture()
        let snapshot = fixture.snapshot
        let updated = YearInReviewSource(scope: fixture.index.scope, memberGroupID: Club.group, libraryRevision: 8,
                                         watched: Club.watched, backlog: [], members: Club.members)
        let newer = try #require(updated)
        let other = try Club.source(groupID: "other")
        let tomorrow = YearInReviewCalendar(now: Club.instant("2026-10-01T10:00:00Z"),
                                             timeZone: TimeZone(secondsFromGMT: 0)!)
        let next = try Club.source().index(calendar: tomorrow)
        for index in [next, newer.index(calendar: Club.calendar), other.index(calendar: Club.calendar)] {
            let mismatch = Scenes.make(index: index, snapshot: snapshot, calendar: fixture.calendar, checkpoint: {})
            #expect(mismatch == nil)
        }
        let past = try await Fixture(year: 2025)
        let differentYear = Scenes.make(index: fixture.index, snapshot: snapshot,
                                        calendar: past.calendar, checkpoint: {})
        #expect(differentYear == nil)
        #expect(past.snapshot.report.filmCount == 4 && past.scenes.awards.first?.film.title == "Strand")
    }

    @Test func anotherCalendarOrChangedOwnRatingCannotReviveAQuestion() async throws {
        let original = try await Fixture()
        var movies = Club.watched
        movies[1].title = "Vorher"
        let renamed = try await Fixture(movies)
        let other = try await Fixture(member: Club.b)
        for calendar in [renamed.calendar, other.calendar] {
            let mixed = Scenes.make(index: original.index, snapshot: original.snapshot,
                                    calendar: calendar, checkpoint: {})
            #expect(mixed == nil)
        }
        movies[1] = Club.watched[1]
        movies[1].ratings[0].fazitScore = 7
        let updated = try Club.source(movies).index(calendar: Club.calendar)
        let stale = Scenes.make(index: updated, snapshot: original.snapshot,
                                calendar: original.calendar, checkpoint: {})
        #expect(stale == nil)
    }

    @Test func cancellationCannotReturnPartialPosterOrScoreEvidence() async throws {
        let fixture = try await Fixture()
        var count = 0
        do {
            _ = try Scenes.make(index: fixture.index, snapshot: fixture.snapshot, calendar: fixture.calendar) {
                count += 1
                if count == 3 { throw CancellationError() }
            }
            Issue.record("Abgebrochene Projektion hat Szenen freigegeben.")
        } catch is CancellationError {
            #expect(count == 3)
        }
    }
}
