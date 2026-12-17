# Empfehlungen 04/11 · Clubempfehlungen an die echte Suche anschließen

Stand 17.12.2026 auf dem eingereichten PR03-Projekt einschließlich FIX15.
Die Nummerierung folgt dem ursprünglichen Prompt. Gewichtung und gezielte
Vielfalt gehören zu PR03. PR04 aktiviert dessen Standardmodus in der Suche.
Formeln und Versionsnummern bleiben erhalten.

## Änderungen und Besitz

- `AppShellDiscoverView` und `MovieSearchSheetView` verwenden bereits die
  benötigten Stores. `MovieSearchCollection` und `MovieSearchDiscoveryReader`
  beobachten diese Instanzen. `MovieSearchProfileGuard` und der bisherige
  Aktionskontext sichern die Auswahl für Schreibaktionen.
- `MovieSearchDiscoveryInput` baut die Eingabe für den Leseweg der
  Collection und des Modells. `MovieSearchDiscoveryPreferences`,
  `MovieSearchReadKey`, `MovieSearchDiscoveryRead` und
  `MovieSearchDiscoveryBinding` trennen Transport, Filter und lokalen
  Stand. Die teuren Schritte laufen außerhalb des MainActor.
- `MovieSearchView` und `MovieSearchViewModel` binden die Collection
  beim Erscheinen und bei Änderungen. Lifecycle, BoundDiscovery,
  DiscoveryState und Recommendations schützen Zustandswechsel,
  Neuversuche, sichtbare Arbeit und späte Antworten. Die alte
  Initialisierung für getrennte Modelltests bleibt verwendbar.
- `MovieDiscoveryShelfLoader.Subscription` und `MovieDiscoveryStoredResponse`
  bereiten die neutrale Lieferung für jeden Abonnenten getrennt auf.
  `MovieDiscoveryShelfState` behält seine bestehenden Zustandsregeln.
  `MovieDiscoveryShelfValue` erhält ein optionales lokales Ergebnis.
- `MovieSearchClubProjection`, `MovieSearchClubJob` und
  `MovieSearchClubResult` führen den Versuch bis zur Veröffentlichung.
  `MovieSearchClubEvidence` vergleicht wirksame Beiträge einschließlich
  ihrer Zuordnung. `MovieRecommendationSeeds` unterstützt dafür Gleichheit.
  `MovieTasteCalculator`, `MovieRecommendationPool` und
  `MovieRecommendationRanker` liefern die Reihenfolge und die Belege.
  Die sichtbare Erklärung gehört zum folgenden Schritt.

Der [Empfehlungsvertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md)
enthält die Kontrollrechnung sowie die Abbruch- und Fristenregeln.
Cacheformat, CloudKit, Bewertungsjournal, Entwürfe, Refresh, fünf Tabs,
Navigation und die bestehende Messmatrix bleiben erhalten.

## Nachweise im Target filmfreaksTests

| Suite | Methoden | Erwartung |
| --- | ---: | --- |
| `MovieSearchClubRankingTests` | 3 | Lokales Speichern, unveränderter Plan, Wechsel von Rang und Beleg, keine zusätzliche Wertung für Kommentartext, Mitglieds- und Merkmalskorrektur, anderer Gewinner durch `updatedAt` |
| `MovieSearchClubSharingTests` | 1 | Zwei Fenster, ein gemeinsamer Abruf, unterschiedliche Ausschlüsse und lokale Titel, drittes Fenster mit neuer Instanz des Datei-Caches |
| `MovieSearchClubLifetimeTests` | 3 | Planwechsel durch Datum, gezielter neuer Abruf, unabhängige Reihe, reguläre Revalidierung, Ersatz, Teilfehler und Retry |
| `MovieSearchClubPoolTests` | 2 | Der dreizehnte Rohtreffer kann führen. Unabhängige Antwort vor dem SwiftUI-Beobachter bei geändertem Plan |
| `MovieSearchClubProjectionRaceTests` | 3 | Fünf unabhängige Reihen während gehaltener Wertung, neues Mitglied vor Beobachter, Gruppe A → B → A |
| `MovieSearchClubProjectionLifetimeTests` | 3 | Query, Fokus, Szene, laufende Titelsuche, Suspend und expliziter Abbruch als sechs Argumente einer Methode. Frist während der Berechnung und Rückkehr mit Scrollankern |
| `MovieSearchClubRefreshTests` | 4 | Gezielte andere Reihe, gültige Karten während Gesamtrefresh, älterer wartender Aufrufer, fehlende Aktivierung und Cache-Reparatur |

`MovieSearchClubTestWindow` und `MovieSearchClubTestTransport` verbinden
die isolierte Schreibfixture mit echten lokalen Antworten des
`MovieDiscoveryService` und dessen Dateiweg. Sie zählen Ereignisabos,
Endpunktaufrufe und Wertungen separat. `MovieSearchClubRaceFixture`
und `MovieSearchClubRaceProbe` halten Aufträge gezielt an und lassen
abgebrochene Arbeiten zurückkehren. Die Uhren, Quellen und Defaults
stammen aus den lokalen Fixtures. Kein Rückgriff auf Messdaten.

Die Referenz `MovieSearchViewModelPersistentDiscoveryTests.ratingsInvalidateOnlyWhenExistingRecommendationSeedChoiceChanges`
mit ihren Aufrufzahlen bleibt erhalten. Ebenfalls zu prüfen sind
`MovieSearchViewModelProgressRaceTests`, `MovieSearchViewModelProgressTests`,
`MovieDiscoveryShelfLoaderTests`, die Service- und Cachetests, die
bisherigen Suchtests sowie die Profil- und Rangtests von PR01 und PR03.
Der zusätzliche gezielte Retry verwendet `MovieDiscoverySnapshotTestClient`
für Popularität und den echten lokalen Service für die Clubreihe.

## Noch auf dem Mac zu prüfen

1. Debug und Release des Schemes `filmfreaks` für einen iOS-Simulator
   bauen. Neue Warnungen prüfen.
2. `Tools/TMCSimulator/TEST.command` mit `unit` starten. Im Ergebnis die
   sieben neuen Suiten und die Referenzfälle prüfen. `quick` allein
   umfasst diese Methoden nicht.
3. Mit `SUCHE.command` aus der Lieferung auf demselben dedizierten
   iOS-Simulator die zwei Methoden von `MovieSearchProgressUITests` und
   sechs von `MovieSearchRefinementUITests` ausführen. Dabei werden
   Reihenstatus, Retry, Refresh, Tabwechsel, Scrollanker, Titelsuche,
   Pagination, Dynamic Type und Bestandsaktionen geprüft.
4. Nur isoliert mit DataSafety und lokalen Abhängigkeiten arbeiten.
   Produktive Dateien, Defaults, Live-Umgebung, CloudKit, TMDb und
   Bildserver bleiben gesperrt. Kein physisches iPhone. Ergebnis, Sprache,
   Preferences und gegebenenfalls Diagnosesammlung getrennt prüfen.
   Die erneute Gesamtabnahme bleibt offen.
