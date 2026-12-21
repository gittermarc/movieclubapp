import Testing
@testable import filmfreaks

struct SettingsSearchSectionTests {
    @Test(arguments: ["Export", "Sammlung", "Bewertungen", "Datei", "Tabelle", "JSON", "CSV",
                      "sammlung EXPORTIEREN", "Datei, CSV", "Bewertungen Tabelle"])
    func exportAppearsOnceAndOnlyInTheWindow(query: String) {
        let hits = SettingsSearchSection.matching(query)
        #expect(hits.filter { $0 == .collectionExport }.count == 1)
        let compatibility = SettingsSearchSection.matching(query, includesExport: false)
        #expect(compatibility == hits.filter { $0 != .collectionExport })
    }

    @Test func exportRemainsDistinctFromRecoveryAndNeverIndexesPersonalData() {
        #expect(SettingsSearchSection.matching("Sammlung") == [.collectionExport, .sync, .recovery])
        #expect(SettingsSearchSection.matching("Bewertungen") == [.collectionExport, .recovery])
        #expect(SettingsSearchSection.matching("Sammlung wiederherstellen") == [.recovery])
        #expect(SettingsSearchSection.matching("Sammlung Export") == [.collectionExport])
        #expect(SettingsSearchSection.matching("Export iCloud").isEmpty)
        #expect(SettingsSearchSection.matching("Cache CSV").isEmpty)
        #expect(SettingsSearchSection.matching("Brücke").isEmpty)
        #expect(SettingsSearchSection.matching("Noch einmal sehen").isEmpty)
        #expect(SettingsSearchSection.matching("", includesExport: false) ==
                SettingsSearchSection.allCases.filter { $0 != .collectionExport })
    }

    @Test(arguments: ["", "   ", "\n\t", " - "])
    func emptyQueryShowsEveryExistingSection(query: String) {
        #expect(SettingsSearchSection.matching(query) == SettingsSearchSection.allCases)
        #expect(!SettingsSearchSection.isFiltering(query))
    }

    @Test(arguments: ["Schrift", "dark mode", "AKZENTFARBE", "Darstellung"])
    func appearanceOptionsAreDiscoverable(query: String) {
        #expect(SettingsSearchSection.matching(query) == [.display])
    }

    @Test(arguments: ["Ausgeblendete Empfehlungen", "VORSCHLAGE", "Für mich ausblenden",
                      "wieder einblenden", "Empfehlungen versteckt", "Mehr wie dieser Film"])
    func hiddenRecommendationsAreDiscoverableWithoutSearchingPersonalTitles(query: String) {
        #expect(SettingsSearchSection.matching(query) == [.hiddenRecommendations])
        #expect(SettingsSearchSection.matching("Blaue Stunde").isEmpty)
        #expect(SettingsSearchSection.matching("Ausgeblendete Anbieter").isEmpty)
    }

    @Test func commonTermsFindTheExistingSettingsWithoutTriggeringActions() {
        #expect(SettingsSearchSection.matching("Speicherplatz") == [.cache])
        #expect(SettingsSearchSection.matching("Cache löschen") == [.cache])
        #expect(SettingsSearchSection.matching("Anbieter") == [.streaming])
        #expect(SettingsSearchSection.matching("Streaming-Land") == [.streaming])
        #expect(SettingsSearchSection.matching("wiederherstellen") == [.recovery])
        #expect(SettingsSearchSection.matching("Datenschutz") == [.info])
        #expect(SettingsSearchSection.matching("Hilfe") == [.about])
        #expect(SettingsSearchSection.matching("Sync") == [.sync])
        #expect(SettingsSearchSection.matching("Fehler") == [.sync, .groups])
    }

    @Test func normalizationHandlesCaseDiacriticsAndWordOrder() {
        #expect(SettingsSearchSection.matching("anderungen") == [.sync])
        #expect(SettingsSearchSection.matching("LÄNDER") == [.streaming])
        #expect(SettingsSearchSection.matching("  löschen   CACHE  ") == [.cache])
    }

    @Test func allWordsMustMatchWithinOneSection() {
        #expect(SettingsSearchSection.matching("Schrift Anbieter").isEmpty)
        #expect(SettingsSearchSection.matching("nichtvorhandeneinstellung").isEmpty)
        #expect(SettingsSearchSection.matching("iCloud") == [.sync, .groups, .recovery])
    }

    @Test func relocatedDetailsAndIndependentRatingModeRemainDiscoverable() {
        #expect(SettingsSearchSection.matching("Syncdetails") == [.sync])
        #expect(SettingsSearchSection.matching("Gruppendiagnose") == [.groups])
        #expect(SettingsSearchSection.matching("Gruppen-ID") == [.groups])
        #expect(SettingsSearchSection.matching("Bewertungsmaßstab") == [.display])
        #expect(SettingsSearchSection.matching("Fazit") == [.display])
        #expect(SettingsSearchSection.isFiltering("Wiederherstellung"))
        #expect(SettingsSearchSection.matching("Wiederherstellung") == [.recovery])
    }
}
