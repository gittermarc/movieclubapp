import Testing
@testable import filmfreaks

nonisolated struct ContentListCountPresentationTests {
    @Test func unrestrictedCountNamesTheActiveListTotal() {
        let presentation = ContentListCountPresentation.make(
            totalCount: 45, resultCount: 45, hasRestrictions: false, isCurrent: true
        )
        #expect(presentation.text == "45")
        #expect(presentation.accessibilityLabel == "45 Filme")
        #expect(ContentListCountPresentation.make(
            totalCount: 1, resultCount: nil, hasRestrictions: false, isCurrent: true
        ).accessibilityLabel == "1 Film")
    }

    @Test(arguments: [0, 12, 45])
    func restrictedCountKeepsTheDenominatorEvenWhenEveryMovieMatches(result: Int) {
        let presentation = ContentListCountPresentation.make(
            totalCount: 45, resultCount: result, hasRestrictions: true, isCurrent: true
        )
        #expect(presentation.text == "\(result) von 45")
        #expect(presentation.accessibilityLabel == "\(result) von 45 Filmen")
    }

    @Test func anEmptySourceIsZeroRatherThanAnUnknownCount() {
        let presentation = ContentListCountPresentation.make(
            totalCount: 0, resultCount: 0, hasRestrictions: false, isCurrent: true
        )
        #expect(presentation.text == "0")
        #expect(presentation.accessibilityLabel == "0 Filme")
    }

    @Test func aPendingSnapshotNeverReportsItsOldResultCount() {
        let presentation = ContentListCountPresentation.make(
            totalCount: 45, resultCount: 12, hasRestrictions: true, isCurrent: false
        )
        #expect(presentation.text == "Wird aktualisiert …")
        #expect(presentation.accessibilityLabel == "Ergebnisse werden aktualisiert")
    }

    @Test func anUnavailablePersonalContextHasNoInventedZeroResult() {
        let presentation = ContentListCountPresentation.make(
            totalCount: 45, resultCount: nil, hasRestrictions: true, isCurrent: true
        )
        #expect(presentation.text == "– von 45")
        #expect(presentation.accessibilityLabel == "Keine verfügbare Ergebnisanzahl, 45 Filme insgesamt")
    }
}
