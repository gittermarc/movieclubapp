import Testing
@testable import filmfreaks

struct MovieMetadataAdditionalFactsPresentationTests {
    @Test func retainsRichFactsWithoutRepeatingVisibleRuntimeOrSupplementalFields() throws {
        let source = MovieFactsPresentation(items: [
            MovieFactItem(id: "runtime", title: "Laufzeit", value: "142 Min.", systemImage: "clock"),
            MovieFactItem(id: "releaseDate", title: "Kinostart", value: "24.11.2016 (DE)", systemImage: "calendar"),
            MovieFactItem(id: "originalTitle", title: "Originaltitel", value: "Arrival", systemImage: "text.quote"),
            MovieFactItem(id: "budget", title: "Budget", value: "47 Mio. $", systemImage: "banknote")
        ], certification: nil)
        let result = try #require(MovieMetadataAdditionalFactsPresentation.make(
            releaseDateText: "11.11.2016", originalTitleText: "Arrival",
            originalLanguageText: "Englisch", factsPresentation: source
        ))
        #expect(result.items.map(\.id) == ["releaseDate", "originalTitle", "budget", "originalLanguage"])
        #expect(result.items.first?.value == "24.11.2016 (DE)")
        #expect(source.items.count == 4)
    }

    @Test func preservesSupplementalMetadataWithoutLoadedFactsAndOmitsEmptyValues() throws {
        let result = try #require(MovieMetadataAdditionalFactsPresentation.make(
            releaseDateText: "  01.01.2020  ", originalTitleText: "Originaltitel",
            originalLanguageText: "  ", factsPresentation: nil
        ))
        #expect(result.items.map(\.id) == ["releaseDate", "originalTitle"])
        #expect(result.items.first?.value == "01.01.2020")
        #expect(MovieMetadataAdditionalFactsPresentation.make(
            releaseDateText: nil, originalTitleText: nil,
            originalLanguageText: nil, factsPresentation: nil
        ) == nil)
    }

    @Test func runtimeAloneDoesNotCreateAnEmptyDisclosure() {
        let source = MovieFactsPresentation(items: [
            MovieFactItem(id: "runtime", title: "Laufzeit", value: "90 Min.", systemImage: "clock")
        ], certification: nil)
        #expect(MovieMetadataAdditionalFactsPresentation.make(
            releaseDateText: nil, originalTitleText: nil,
            originalLanguageText: nil, factsPresentation: source
        ) == nil)
    }
}
