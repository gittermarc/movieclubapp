import Testing
@testable import filmfreaks

struct MovieMetadataHeroPresentationTests {
    @Test func preservesLongTitlesAndNamesTheActualRatingSources() {
        let title = "Die außergewöhnlich lange Reise durch alle fünf Stadtteile von New York und ihre unvergesslichen Geschichten"
        let presentation = MovieMetadataHeroPresentation(
            title: title, year: " 2026 ", tmdbRating: 7.4, groupRating: 8.2,
            runtime: " 148 Min. ", certification: "FSK 12"
        )

        #expect(presentation.title == title)
        #expect(presentation.year == "2026")
        #expect(presentation.ratings.map(\.source) == ["TMDb", "Gruppe"])
        #expect(presentation.ratings[0].accessibilityText.contains("TMDb"))
        #expect(presentation.ratings[1].accessibilityText.contains("Gruppe"))
        #expect(presentation.metadata == ["148 Min.", "FSK 12"])
    }

    @Test func missingMetadataAndUnassignedScoresAreOmitted() {
        let presentation = MovieMetadataHeroPresentation(
            title: "Film ohne Metadaten", year: " \n", tmdbRating: 0, groupRating: nil,
            runtime: nil, certification: " "
        )

        #expect(presentation.title == "Film ohne Metadaten")
        #expect(presentation.year == nil)
        #expect(presentation.ratings.isEmpty)
        #expect(presentation.metadata.isEmpty)
    }

    @Test func invalidNumbersNeverBecomeVisibleRatings() {
        let presentation = MovieMetadataHeroPresentation(
            title: " ", year: nil, tmdbRating: .nan, groupRating: .infinity,
            runtime: nil, certification: nil
        )
        #expect(presentation.ratings.isEmpty)
        #expect(!presentation.title.isEmpty)
    }
}
