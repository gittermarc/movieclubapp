import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewCardPrivacyTests {
    private typealias History = YearInReviewHistory
    private typealias Fixture = YearInReviewCardFixture
    private typealias Highlight = YearInReviewCardHighlight
    private typealias Text = YearInReviewCardText

    @Test func unmodifiedHistoryDefaultsAndIndependentOptInsMatchTheEntireCard() throws {
        let fixture = try Fixture()
        for personal in [false, true] {
            var editor = try (personal ? fixture.ownEditor() : fixture.clubEditor())
            let header = [
                "The Movie Club", personal ? "Mein Jahr 2026" : "Unser Jahr 2026", "Stand 30. September 2026",
                personal ? "Filme mit meinem Beitrag · 4" : "Filme im Club · 5"
            ]
            let month = Highlight.month(number: 3, filmCount: 3)
            let genre = Highlight.genre(name: "Thriller", filmCount: 3)
            let average = Highlight.average(value: personal ? 23.0 / 3.0 : 8.625,
                                            numericCount: personal ? 3 : 8, filmCount: 3)
            let monthLine = "Stärkster Monat · März mit 3 Filmen"
            let genreLine = "Häufigstes Genre · Thriller bei 3 Filmen"
            let averageLine = personal ? "Mein Durchschnitt · 7,667 von 10 aus 3 eigenen Noten zu 3 Filmen"
                                       : "Durchschnitt · 8,625 von 10 aus 8 Noten zu 3 Filmen"
            let initial = editor.content
            #expect(initial.year == 2026)
            #expect(initial.perspective == (personal ? .personal : .club))
            #expect(initial.filmCount == (personal ? 4 : 5))
            #expect(initial.cutoff?.month == 9)
            #expect(initial.cutoff?.day == 30)
            #expect(editor.titleCandidate == "Flut")
            #expect(!editor.isSelected(.average))
            #expect(!editor.isSelected(.title))
            check(initial, highlights: [month, genre], lines: header + [monthLine, genreLine])

            editor.set(.average, enabled: true)
            #expect(editor.isAtLimit)
            editor.set(.title, enabled: true)
            #expect(!editor.isSelected(.title))
            check(editor.content, highlights: [month, genre, average], lines: header + [monthLine, genreLine, averageLine])
            editor.set(.month, enabled: false)
            editor.set(.title, enabled: true)
            check(editor.content, highlights: [genre, average, .title("Flut")],
                  lines: header + [genreLine, averageLine, "Spitzenfilm · Flut"])
            editor.set(.average, enabled: false)
            check(editor.content, highlights: [genre, .title("Flut")], lines: header + [genreLine, "Spitzenfilm · Flut"])
            editor.set(.title, enabled: false)
            editor.set(.genre, enabled: false)
            check(editor.content, highlights: [], lines: header)
            check(initial, highlights: [month, genre], lines: header + [monthLine, genreLine])
        }
    }

    @Test func privateEvidenceCannotReachAnyOfTheFifteenAllowedCombinationsPerPerspective() throws {
        let fixture = try privateHistory()
        let mine = try fixture.personal()
        // These private details really are present on the other side of the projection.
        #expect(fixture.club.leadingMemberName == "PRIVATE-MEMBER-A")
        #expect(mine.peerNames[History.b.id] == "PRIVATE-MEMBER-B")
        #expect(mine.report.directors.mostFrequent.examples.first?.name == "PRIVATE-DIRECTOR")
        #expect(mine.report.cast.mostFrequent.examples.first?.name == "PRIVATE-CAST")
        let options: [YearInReviewCardOption] = [.month, .genre, .average, .title]

        for personal in [false, true] {
            let start = try (personal ? fixture.ownEditor() : fixture.clubEditor())
            let title = personal ? "Sommer" : "Winter"
            #expect(start.titleCandidate == title)
            let header = [
                "The Movie Club", personal ? "Mein Jahr 2026" : "Unser Jahr 2026", "Stand 30. September 2026",
                personal ? "Filme mit meinem Beitrag · 4" : "Filme im Club · 4"
            ]
            let facts: [Highlight] = [
                .month(number: 9, filmCount: 4), .genre(name: "Thriller", filmCount: 4),
                .average(value: personal ? 7 : 55.0 / 9.0, numericCount: personal ? 3 : 9, filmCount: 3),
                .title(title)
            ]
            let labels = [
                "Stärkster Monat · September mit 4 Filmen", "Häufigstes Genre · Thriller bei 4 Filmen",
                personal ? "Mein Durchschnitt · 7 von 10 aus 3 eigenen Noten zu 3 Filmen"
                         : "Durchschnitt · 6,111 von 10 aus 9 Noten zu 3 Filmen",
                personal ? "Spitzenfilm · Sommer" : "Spitzenfilm · Winter"
            ]
            for mask in 0..<15 {
                var editor = start
                for option in options { editor.set(option, enabled: false) }
                let selected = options.indices.filter { (mask & (1 << $0)) != 0 }
                for index in selected.reversed() { editor.set(options[index], enabled: true) }
                let card = editor.content
                #expect(card.perspective == (personal ? .personal : .club))
                #expect(card.year == 2026)
                #expect(card.filmCount == 4)
                #expect(card.cutoff?.month == 9)
                #expect(card.cutoff?.day == 30)
                check(card, highlights: selected.map { facts[$0] }, lines: header + selected.map { labels[$0] })
            }
        }
    }

    @Test func completedYearHasNoCutoffAndMayContainOnlyTheBase() throws {
        let fixture = try Fixture(year: 2025)
        let card = try fixture.clubEditor().content
        #expect(card.year == 2025)
        #expect(card.perspective == .club)
        #expect(card.cutoff == nil)
        #expect(card.filmCount == 4)
        check(card, highlights: [], lines: ["The Movie Club", "Unser Jahr 2025", "Filme im Club · 4"])
    }

    private func check(_ card: YearInReviewCardContent, highlights: [Highlight], lines: [String]) {
        // Equality alone cannot detect newly added fields that have no matching visible text.
        let fields = Mirror(reflecting: card).children.map { $0.label ?? "" }.sorted()
        #expect(fields == ["cutoff", "filmCount", "highlights", "perspective", "year"])
        if let cutoff = card.cutoff {
            let labels = Mirror(reflecting: cutoff).children.map { $0.label ?? "" }.sorted()
            #expect(labels == ["day", "month"])
        }
        #expect(card.highlights == highlights)
        #expect(Text.heading(for: card) == lines[1])
        #expect(Text.lines(for: card) == lines)
        #expect(Text.plainText(for: card) == lines.joined(separator: "\n"))
    }

    private func privateHistory() throws -> Fixture {
        let group = "PRIVATE-GROUP-ID"
        let a = User(id: History.a.id, name: "PRIVATE-MEMBER-A")
        let b = User(id: History.b.id, name: "PRIVATE-MEMBER-B")
        let c = User(id: History.c.id, name: "PRIVATE-MEMBER-C")
        // A gives 5 + 7 + 9 = 21. B gives 22 and C gives 12. Club total 55.
        // Club peak on Winter, personal peak on Sommer, private peer B.
        var films = [
            History.film(31, "PRIVATE-OTHER-FILM", History.now, [
                History.row(70, a, 5), History.row(71, b, 6), History.row(72, c, 1)
            ]),
            History.film(32, "Winter", History.now, [
                History.row(73, a, 7), History.row(74, b, 8), History.row(75, c, 10)
            ]),
            History.film(33, "Sommer", History.now, [
                History.row(76, a, 9), History.row(77, b, 8), History.row(78, c, 1)
            ]),
            History.film(34, "PRIVATE-TEXT-FILM", History.now, [
                History.row(79, a, nil, comment: "PRIVATE-COMMENT")
            ])
        ]
        for index in films.indices {
            films[index].groupId = group
            films[index].groupName = "PRIVATE-GROUP-NAME"
            films[index].watchedLocation = "PRIVATE-LOCATION"
            films[index].posterPath = "/PRIVATE-POSTER"
            films[index].suggestedBy = "PRIVATE-SUGGESTION"
            films[index].tmdbId = 987654
            films[index].directors = [CastMember(personId: 876543, name: "PRIVATE-DIRECTOR")]
            films[index].cast = [CastMember(personId: 765432, name: "PRIVATE-CAST")]
            films[index].genres = ["PRIVATE-GENRE"]
            films[index].genreIds = [53, 53]
        }
        return try Fixture(films, members: [a, b, c], group: group)
    }
}
