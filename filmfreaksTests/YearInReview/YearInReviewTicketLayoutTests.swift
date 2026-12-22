#if DEBUG && targetEnvironment(simulator)
import CoreFoundation
internal import CoreGraphics
import CoreText
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewTicketLayoutTests {
    private typealias Ticket = YearInReviewTicketLayout
    private typealias Fixture = YearInReviewCardFixture
    private typealias History = YearInReviewHistory

    @Test func bothReadingOrdersMatchTheWholeCardForAllPermittedSelections() throws {
        try requireIsolation()
        let fixture = try Fixture()
        let editors = try [fixture.clubEditor(), fixture.ownEditor()]
        for original in editors {
            let options: [YearInReviewCardOption] = [.month, .genre, .average, .title]
            for mask in 0..<15 {
                var editor = original
                for option in options { editor.set(option, enabled: false) }
                for (index, option) in options.enumerated() where mask & (1 << index) != 0 {
                    editor.set(option, enabled: true)
                }
                let ticket = try Ticket.make(for: editor.content)
                try verify(ticket, content: editor.content)
                #expect(editor.content.highlights.count == mask.nonzeroBitCount)
                #expect(ticket.rules.count == max(0, mask.nonzeroBitCount - 1))
                if editor.isSelected(.title) {
                    let poster = try Ticket.make(for: editor.content, hasCover: true)
                    try verify(poster, content: editor.content)
                    #expect(poster.rules.count == ticket.rules.count)
                    #expect(poster.stage.coverBounds != nil)
                }
            }
        }
        let last = try Fixture(year: 2025).clubEditor().content
        let fullYear = try Ticket.make(for: last)
        try verify(fullYear, content: last)
        #expect(fullYear.placements.map(\.role) == [.brand, .heading, .filmLabel, .filmCount])
    }

    @Test func oneAndFiveThousandFilmTicketsKeepAllDigitsAndTheRealMonth() async throws {
        try requireIsolation()
        for total in [1, 5000] {
            let films = (0..<total).map { index -> Movie in
                var film = History.film(90, "Kino", History.now)
                film.id = UUID(uuid: (7, 0, 0, 0, 0, 0, 64, 0, 128, 0, 0, 0, 0, 0,
                                      UInt8(index / 256), UInt8(index % 256)))
                return film
            }
            let content = try Fixture(films).clubEditor().content
            let ticket = try Ticket.make(for: content)
            try verify(ticket, content: content)
            let digits = ticket.placements.filter { $0.role == .filmCount }
            #expect(digits.map(\.type.source) == [String(total)])
            let expected = total == 1 ? "September mit 1 Film" : "September mit 5000 Filmen"
            let detail = ticket.placements.filter { $0.role == .value(0) }.map(\.type.source).joined()
            #expect(detail == expected)
            let preview = try await YearInReviewPreviewRenderer.local.preview(content, version: .current)
            let image = try YearInReviewPNGProbe.decode(preview.png)
            let raw = YearInReviewInkProbe(image: image, layout: ticket)
            let probe = try #require(raw)
            #expect(probe.hasContent(highlights: 1))
            #expect(preview.text.contains("Filme im Club · \(total)\n"))
        }
    }

    private func verify(_ ticket: Ticket, content: YearInReviewCardContent) throws {
        #expect(ticket.personal == (content.perspective == .personal))
        let lines = ticket.placements
        var reading: [String] = []
        var previous: Ticket.Role?
        let safe = CGRect(x: 86, y: 66, width: 908, height: 1172)
        let panel = ticket.stage.panel
        #expect(panel.maxY + 18 <= ticket.tear)
        if let frame = ticket.stage.coverBounds {
            #expect(panel.contains(frame))
            #expect(!ticket.stage.clearArea.intersects(frame))
        }
        for (index, placement) in lines.enumerated() {
            let type = placement.type
            #expect(type.size >= 32)
            #expect(safe.contains(placement.frame))
            let boxWithGap = placement.frame.insetBy(dx: -1, dy: -1)
            for other in lines.prefix(index) {
                #expect(!boxWithGap.intersects(other.frame.insetBy(dx: -1, dy: -1)))
            }
            for separator in ticket.rules {
                #expect(!boxWithGap.intersects(separator))
                #expect(separator.minY > ticket.tear && safe.contains(separator))
            }
            #expect(ticket.stage.coverBounds?.intersects(boxWithGap) != true)
            switch placement.role {
            case .brand, .heading:
                #expect(boxWithGap.maxY < panel.minY)
            case .filmCount, .filmLabel:
                #expect(ticket.stage.clearArea.contains(placement.frame))
                #expect(panel.contains(boxWithGap))
            case .cutoff, .caption, .value:
                #expect(boxWithGap.minY > ticket.tear + 8)
            }
            let box = type.bounds.offsetBy(dx: placement.origin.x, dy: placement.origin.y)
            #expect(abs(1350 - box.maxY - placement.frame.minY) < 0.01)
            #expect(abs(box.minX - placement.frame.minX) < 0.01)
            #expect(CTLineGetGlyphCount(type.line) > 0)
            #expect(CTLineGetStringRange(type.line).length == type.source.utf16.count)
            let ink = CTLineGetBoundsWithOptions(type.line, [.useGlyphPathBounds])
            if !ink.isEmpty { #expect(type.bounds.contains(ink)) }
            let images = CTLineGetImageBounds(type.line, nil)
            if !images.isEmpty { #expect(type.bounds.contains(images)) }
            let text = type.source
            switch placement.role {
            case .brand, .heading, .cutoff, .filmLabel, .caption:
                reading.append(text)
            case .filmCount, .value:
                let popped = reading.popLast()
                let last = try #require(popped)
                reading.append(last + (previous == placement.role ? "" : " · ") + text)
            }
            previous = placement.role
        }
        let expected = YearInReviewCardText.plainText(for: content)
        let actual = reading.joined(separator: "\n")
        #expect(actual.utf8.elementsEqual(expected.utf8))
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }
}
#endif
