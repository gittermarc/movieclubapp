#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// For the PR01 history in 2026, both the club and A have all four options.
@MainActor
extension YearInReviewModel {
    func openDefaultHistoryCard(_ expected: YearInReviewPerspective) throws -> UUID {
        try #require(canOpenCard)
        openCard(generation: generation)
        let token = try #require(cardID)
        let editor = try #require(cardEditor)
        #expect(editor.content.year == 2026)
        #expect(editor.content.perspective == expected)
        #expect(editor.content.filmCount == (expected == .club ? 5 : 4))
        #expect(editor.isSelected(.month))
        #expect(editor.isSelected(.genre))
        #expect(editor.isAvailable(.average))
        #expect(editor.isAvailable(.title))
        #expect(editor.titleCandidate == "Flut")
        #expect(!editor.isSelected(.average))
        #expect(!editor.isSelected(.title))
        #expect(!editor.isAtLimit)
        return token
    }

    func chooseHistoryCardExtras(_ expected: YearInReviewPerspective) throws -> UUID {
        let token = try openDefaultHistoryCard(expected)
        setCardOption(.genre, enabled: false, cardID: token)
        setCardOption(.title, enabled: true, cardID: token)
        setCardOption(.average, enabled: true, cardID: token)
        let editor = try #require(cardEditor)
        try #require(editor.isSelected(.title))
        try #require(editor.isSelected(.average))
        #expect(editor.isAtLimit)
        return token
    }

    func expectRetiredCard(_ token: UUID) {
        #expect(cardEditor == nil)
        #expect(cardID == nil)
        setCardOption(.title, enabled: true, cardID: token)
        setCardOption(.average, enabled: true, cardID: token)
        #expect(cardEditor == nil)
        #expect(cardID == nil)
    }
}
#endif
