import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewCardTitleTests {
    private typealias History = YearInReviewHistory
    private typealias Fixture = YearInReviewCardFixture
    private typealias Text = YearInReviewCardText

    @Test func aSingleFazitOutranksCriteriaInTheScoreButCannotAuthorizeItsClubTitle() throws {
        let d = User(id: History.id(6), name: "D")
        let rows = [
            History.row(80, History.a, 10), History.row(81, History.b, nil, criteria: [.music: 3]),
            History.row(82, History.c, nil, criteria: [.music: 2]),
            History.row(83, d, nil, criteria: [.music: 1])
        ]
        let film = History.film(30, "Einzelstimme", History.now, rows)
        let fixture = try Fixture([film], members: History.members + [d])
        let club = try fixture.clubEditor()
        #expect(fixture.club.report.totals.numericCount == 4)
        #expect(!club.isAvailable(.title))
        #expect(club.titleCandidate == nil)
        let criteria = History.film(31, "Kriterien", History.now, Array(rows.dropFirst()))
        let other = try Fixture([film, criteria], members: History.members + [d]).clubEditor()
        #expect(other.titleCandidate == "Kriterien")
        #expect(!other.isSelected(.title))
    }

    @Test func exactlyTwoPersonalScoresCanOfferTheWinnersTitleWithoutItsNote() throws {
        let films = [
            History.film(30, "Mein Film", History.now, [History.row(80, History.a, 9)]),
            History.film(31, "Anderer Film", History.now, [History.row(81, History.a, 4)])
        ]
        let fixture = try Fixture(films)
        var editor = try fixture.ownEditor()
        #expect(editor.titleCandidate == "Mein Film")
        #expect(!editor.isAvailable(.average))
        #expect(!editor.isSelected(.title))
        editor.set(.title, enabled: true)
        #expect(editor.content.highlights == [.month(number: 9, filmCount: 2), .title("Mein Film")])
        let expected = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026",
                        "Filme mit meinem Beitrag · 2", "Stärkster Monat · September mit 2 Filmen",
                        "Spitzenfilm · Mein Film"]
        #expect(Text.lines(for: editor.content) == expected)
    }

    @Test func emptyInvisibleOrMultilineWinnersNeverOfferASubstitute() throws {
        let rejected = [
            "", " ", "\u{00A0}", "\t", "\u{200B}", "\u{200D}", " Titel", "Titel ",
            "Titel\u{0000}", "Titel\rZeile", "Titel\nZeile", "Titel\r\nZeile", "Titel\tZeile",
            "Titel\u{0085}Zeile", "Titel\u{2028}Zeile", "Titel\u{2029}Zeile",
            "Titel\u{202E}txt", "Titel\u{2066}ABC\u{2069}", "Titel\u{200B}ABC", "Titel\u{FEFF}ABC",
            "\u{2800}", "\u{3164}", "\u{FE0F}", "Titel\u{200D}", "Titel\u{200C} Text",
            "Titel\u{200D}\u{200D}Text", "Titel\u{FFFD}", "Titel\u{00AD}Text",
            "Ti\u{200D}tel", "Ti\u{200C}tel", "Ti\u{FE0F}tel", "🎞\u{FE0F}\u{FE0F}"
        ]
        for title in rejected {
            let fixture = try history(winner: title)
            let club = try fixture.clubEditor()
            let mine = try fixture.ownEditor()
            for var editor in [club, mine] {
                #expect(!editor.isAvailable(.title))
                #expect(editor.titleCandidate == nil)
                editor.set(.title, enabled: true)
                #expect(!editor.isSelected(.title))
                #expect(editor.content.highlights == [.month(number: 9, filmCount: 2)])
            }
        }
    }

    @Test func longTitlesKeepTheirExactUnicodeBytesOnlyAfterConsent() throws {
        let title = String(repeating: "東京 · مرحبا · Cafe\u{0301} 👩🏽‍🚀 ", count: 100) + "Τέλος"
        let fixture = try history(winner: title)
        let club = try fixture.clubEditor()
        let mine = try fixture.ownEditor()
        for var editor in [club, mine] {
            let candidate = try #require(editor.titleCandidate)
            #expect(Array(candidate.utf8) == Array(title.utf8))
            let initial = editor.content
            #expect(initial.highlights == [.month(number: 9, filmCount: 2)])
            #expect(!Text.plainText(for: initial).contains("東京"))
            editor.set(.title, enabled: true)
            let approved = editor.content
            #expect(approved.highlights == [.month(number: 9, filmCount: 2), .title(title)])
            let lines = Text.lines(for: approved)
            #expect(lines.count == 6)
            let line = try #require(lines.last)
            #expect(Array(line.utf8) == Array(("Spitzenfilm · " + title).utf8))
            #expect(Text.plainText(for: approved) == lines.joined(separator: "\n"))
            editor.set(.title, enabled: false)
            #expect(editor.content == initial)
        }
    }

    @Test func diagnosticDescriptionsCannotRevealHiddenOrSelectedTitles() throws {
        var editor = try history(winner: "PRIVATE-TITLE").clubEditor()
        #expect(String(reflecting: editor) == "YearInReviewCardEditor")
        editor.set(.title, enabled: true)
        #expect(String(reflecting: editor) == "YearInReviewCardEditor")
        #expect(String(reflecting: editor.content) == "YearInReviewCardContent")
        let chosen = try #require(editor.content.highlights.last)
        #expect(chosen == .title("PRIVATE-TITLE"))
        #expect(String(reflecting: chosen) == "YearInReviewCardHighlight")
    }

    private func history(winner: String) throws -> Fixture {
        let first = History.film(30, winner, History.now, [
            History.row(80, History.a, 9, comment: "PRIVATE-COMMENT"), History.row(81, History.b, 8)
        ])
        let second = History.film(31, "Kein Ersatztitel", History.now, [
            History.row(82, History.a, 7), History.row(83, History.b, 6)
        ])
        return try Fixture([first, second])
    }
}
