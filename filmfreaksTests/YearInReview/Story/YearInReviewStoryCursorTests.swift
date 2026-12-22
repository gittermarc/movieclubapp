import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewStoryCursorTests {
    private typealias Cursor = YearInReviewStoryCursor
    private typealias Scene = YearInReviewStoryScene
    private typealias Club = YearInReviewHistory
    private typealias Facts = YearInReviewStoryFacts

    @Test func noFixedLengthNoBoundaryWrapAndNoMissingChapters() throws {
        let cases: [[Scene]] = [
            [.opening], [.opening, .finale], [.calendar, .finale],
            [.opening, .calendar], [.opening, .calendar, .finale],
            [.opening, .calendar, .quiz, .award, .finale],
            [.opening, .calendar, .genres, .finale],
            [.opening, .calendar, .personalAward, .finale],
            [.opening, .calendar, .twin, .personalAward],
            [.opening, .calendar, .memory, .personalAward, .finale],
            [.opening, .calendar, .memory, .twin, .personalAward, .finale],
            [.opening, .calendar, .credits, .finale],
            [.opening, .calendar, .memory, .twin, .credits, .personalAward, .finale],
            [.opening, .calendar, .quiz, .genres, .award, .finale]
        ]
        for scenes in cases {
            var cursor = Cursor()
            #expect(cursor.moving(.next, in: scenes, token: cursor.token) == nil)
            cursor.reset(to: scenes.first)
            #expect(cursor.moving(.previous, in: scenes, token: cursor.token) == nil)
            for chapter in scenes.dropFirst() {
                let next = cursor.moving(.next, in: scenes, token: cursor.token)
                cursor = try #require(next)
                #expect(cursor.scene == chapter)
            }
            #expect(cursor.moving(.next, in: scenes, token: cursor.token) == nil)
            let restart = try #require(cursor.moving(.restart, in: scenes, token: cursor.token))
            #expect(restart.scene == scenes.first && restart.token != cursor.token)
            for chapter in scenes.dropLast().reversed() {
                let previous = cursor.moving(.previous, in: scenes, token: cursor.token)
                cursor = try #require(previous)
                #expect(cursor.scene == chapter)
            }
            let all: [Scene] = [.opening, .calendar, .quiz, .genres, .award, .memory, .twin, .credits,
                                .personalAward, .finale]
            for missing in all where !scenes.contains(missing) {
                #expect(cursor.moving(.jump(missing), in: scenes, token: cursor.token) == nil)
            }
            #expect(cursor.moving(.restart, in: [], token: cursor.token) == nil)
        }
    }

    @Test func chapterListAndReplayInvalidateEveryOldActionEvenAtTheSamePosition() throws {
        let scenes: [Scene] = [.opening, .finale]
        var cursor = Cursor()
        cursor.reset(to: .opening)
        let token = cursor.token
        let list = try #require(cursor.moving(.showChapters, in: scenes, token: token))
        #expect(list.chaptersOpen && list.scene == .opening)
        #expect(list.moving(.next, in: scenes, token: list.token) == nil)
        #expect(list.moving(.jump(.finale), in: scenes, token: token) == nil)
        let restored = try #require(list.moving(.hideChapters, in: scenes, token: list.token))
        #expect(!restored.chaptersOpen && restored.scene == cursor.scene && restored.token != token)
        let last = try #require(restored.moving(.jump(.finale), in: scenes, token: restored.token))
        let replay = try #require(last.moving(.restart, in: scenes, token: last.token))
        #expect(replay.scene == .opening && replay.token != restored.token)
        #expect(replay.moving(.next, in: scenes, token: token) == nil)
        #expect(replay.moving(.next, in: scenes, token: restored.token) == nil)
        #expect(replay.moving(.openCard, in: scenes, token: replay.token) == nil)
    }

    @Test func missingCardAndMissingMeasureAreIndependent() throws {
        let fixture = try YearInReviewCardFixture()
        let club = fixture.club.report
        let facts = try #require(Facts(club: club, perspective: .club, profile: nil,
                                       personal: nil, canOpenCard: false))
        #expect(facts.scenes == [.opening, .calendar, .quiz, .genres, .award])
        #expect(facts.films == 5 && facts.highlight == 10)
        let onlyText = try YearInReviewCardFixture([Club.watched[3]])
        let report = try onlyText.personal().report
        let mine = try #require(Facts(club: onlyText.club.report, perspective: .personal, profile: Club.a.id,
                                      personal: report, canOpenCard: true))
        #expect(mine.scenes == [.opening, .calendar, .finale] && mine.films == 1 && mine.highlight == 0)
    }

    @Test func mismatchedOrEmptyPersonalEvidenceCannotProduceClubPages() throws {
        let fixture = try YearInReviewCardFixture()
        let report = fixture.club.report
        let thisYear = try fixture.personal().report
        let lastYear = try YearInReviewCardFixture(year: 2025).personal().report
        func facts(_ member: UUID?, _ personal: YearInReviewPersonalReport?) -> Facts? {
            Facts(club: report, perspective: .personal, profile: member, personal: personal, canOpenCard: true)
        }
        #expect(facts(nil, thisYear) == nil)
        #expect(facts(Club.b.id, thisYear) == nil)
        #expect(facts(Club.a.id, lastYear) == nil)
        #expect(facts(Club.a.id, nil) == nil)
        let empty = try YearInReviewCardFixture([])
        #expect(Facts(club: empty.club.report, perspective: .club, profile: nil,
                      personal: nil, canOpenCard: true) == nil)
    }
}
