# TMC-EMPFEHLUNGEN-PR 02/11 · Herkunft jedes TMDb-Treffers

**Stand 14.12.2026.** Ausgangspunkt ist die vom Nutzer grün gemeldete
Fassung nach FIX03. Die App, das Scheme und die Targets bleiben in
`filmfreaks.xcodeproj` unverändert. PR02 benötigt weder Datenmigration
noch einen neuen Cache oder eine Änderung des Testplans.

## Produktiver Weg

- Der bestehende Aufrufer `MovieSearchCollection+DiscoveryInput` baut aus
  der aktuellen Sammlung und den Anbieterpräferenzen eine Eingabe. Im
  Request entsteht ein Ausgangsfilmplan. Schlüssel und Abrufe leiten daraus
  nur die öffentlichen Felder der jeweiligen Reihe ab.
- Die Endpunkte von `MovieDiscoveryService.Dependencies` bleiben injizierbar.
  Die eigentlichen Abrufe nutzen `TMDbAPI+Search` für die beiden Endpunkte
  und weiterhin dieselbe erste Seite. Der Abbruch nach 80 Rohplätzen,
  die Reihenfolge der Quellen und die zwei Ladeplätze sind getrennte Grenzen.
- Die ungekürzte Antwort und die für den Verbraucher ausgewählten Karten
  treffen gemeinsam ein. Ein lokal gespeicherter Alt-Titel bleibt unbeachtet.
  Der Reihentitel kann sich deshalb zwischen zwei Fenstern unterscheiden.
  Bei gemischter Herkunft bleibt der Untertitel allgemein.
- `MovieSearchViewModel+Recommendations` übernimmt nur Ereignisse für den
  aktuellen Kontext und beendet den Versuch bei Abbruch. Der bisherige
  Reihenkopf kann nun erste Teilergebnisse, vollständige Daten nach einem
  Fehler und einen Fehler ohne Inhalt unterscheiden. Das Berühren von
  „Erneut versuchen“ aktualisiert nur die betroffene Reihe.
- `MovieSearchIdleContentView`, `MovieSearchDiscoveryCardView`,
  `MovieSearchRecommendationCardView` und der Posterweg behalten ihre
  Eingaben und Identitäten. Das Profil aus PR01 liefert in PR02 weder
  Gewichte noch Kartentexte. Rangfolge und persönliche Gründe folgen später.

Der [Vertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) enthält
die Regeln für Positionen, Widersprüche, Fristen und das Rechenbeispiel.

## Testzuordnung

Die Zahlen beschreiben zusätzliche Methoden im Quellcode. Parametrisierte
Methoden können mehrere Fälle ausführen.

| Typen | Suite und neue Methoden | Erwartung |
|---|---|---|
| `MovieDiscoverySeedBuilder`, `MovieDiscoverySeedPlan`, `MovieDiscoveryRequest`, `MovieDiscoveryTransport`, `MovieSearchDiscoveryInput`, `MovieDiscoveryCacheKey` | `MovieDiscoverySeedBuilderTests` +1, `MovieDiscoveryCacheKeyTests` +3 | Gültige eindeutige IDs, Gruppenmischung, 5/3-Grenze, Titeländerung nur lokal, sechs öffentliche Schlüsselvarianten. |
| `MovieDiscoveryService`, `+Requests`, `+Cache`, `MovieDiscoveryRecommendationPages`, `TMDbMovieResult` | `MovieDiscoveryServiceTests` +13 einschließlich der Erweiterungen `+Sources`, `+Recovery` und `+Interruption` | Reihenfolge, erste gültige Darstellung, Originalpositionen, Genreangaben, Rohbudget, Similar, vollständige Leere, Mischfehler, Ablauf, fehlender Schlüssel, beide Abbruchformen. |
| `MovieDiscoveryOrigin`, `MovieDiscoveryResponse`, `MovieDiscoveryStoredResponse` | `MovieDiscoveryOriginValidationTests` +3, `MovieDiscoveryProvenanceCacheTests` +4 | Belegung und Reihenfolge, unplausible Seiten, Altdatei mit Fremdtitel, frische Negativdatei, neue JSON-Datei nach Neustart von Dateistore und Service, ungekürzter Bestand. |
| `MovieDiscoveryShelfLoader`, `Subscription`, `Flight`, `MovieDiscoveryShelfSource`, `MovieDiscoveryShelfFailure`, `MovieDiscoveryShelfEvent` | `MovieDiscoveryShelfLoaderTests` +3, `MovieDiscoveryServiceProgressTests` +1 | Zwei gleichzeitige Projektionen mit getrennten Titeln, 15 Rohfilme, Ablauf während eines Abrufs, Cacheverlust, negativer Eintrag, Abbruch, bestehende FIFO- und Parallelitätsprüfungen. |
| `MovieDiscoveryShelf`, `MovieDiscoveryShelfValue`, `MovieDiscoveryShelfState`, `MovieDiscoveryLoadResult`, `MovieSearchDiscoverySectionHeaderView`, `MovieSearchDiscoveryShelfView` | `MovieSearchViewModelPartialTests` +5, bestehende `MovieSearchViewModelDiscoveryTests`, `MovieSearchViewModelProgressTests` und `MovieSearchViewModelProgressRaceTests` | Eigene Teilphase, Ablauf nach Frist, kein automatisches Wiederholen, gezielter Versuch, Unterbrechung, Schutz bei Wechsel der Eingabe. |

`MovieDiscoveryOriginFixture` erweitert die synthetische PR01-Historie um
drei öffentliche Seiten. `DiscoveryOriginDiskFixture` erzeugt historische
Dateien unabhängig vom aktuellen Encoder. `MovieDiscoveryLoaderTestSource`,
`MovieDiscoveryProgressTestSupport`, `MovieDiscoverySnapshotTestClient`
und `AppShellUITestDiscoveryProgress` bleiben lokale Testanschlüsse.
Die Performance-Matrix verwendet ihre eigenen Daten.

## Offene native Abnahme auf dem Mac

1. Im Ordner mit `filmfreaks.xcodeproj` den Starter
   `Tools/TMCSimulator/TEST.command` öffnen. Einen eigenen iOS-Simulator
   wählen. Ausschließlich dort automatisch testen. DataSafety muss beim
   Bootstrap greifen. Keine Liveumgebung, produktiven Dateien oder Defaults,
   externen Bild-, TMDb- oder CloudKit-Zugriffe zulassen. Keine Änderung der
   globalen Sprachreihenfolge vornehmen.
2. `quick` voranstellen. In `observation.json` die Sprachprüfung und
   das Protokoll auf Zugriffsmeldungen prüfen. Der Kurzlauf allein führt
   die neuen Tests nicht aus.
3. `unit` auf demselben Simulator ausführen. In `Tests.xcresult` die oben
   genannten Suiten sowie `DataSafetyHostedXCTestTests`,
   `DataSafetyIsolationTests`, `DataSafetyLiveServiceGuardTests`,
   `TMDbMetadataRepositoryCacheTests`, `MovieSearchViewModelTests`,
   `MovieRecommendationsPresentationTests`, `MovieDiscoveryProviderPreferencesTests`
   und die PR01-Tests prüfen. Bei den neuen Fällen sind vier verschiedene
   Karten, sechs Ursprünge und ein lokaler Titel pro eindeutigem Fenster
   die zentralen Kontrollwerte.
4. `ui` prüft die bisherige FIX10-Auswahl mit 14 Fällen. Für die vollständigen
   Such-UI-Tests `full` ausführen oder im bestehenden Testplan auf demselben
   isolierten Simulator gezielt `MovieSearchProgressUITests` und
   `MovieSearchRefinementUITests` starten. Die vorhandenen UI-Fälle prüfen
   Cachekarten, Fehler, gezieltes Wiederholen, Gesamtrefresh, Tabwechsel,
   Rotation, Schrift und Scrollposition. Der neue Teilhinweis wird separat
   über den Zustand und den Headertext im Unit-Target geprüft.
5. Debug und Release für den Simulator auf neue Meldungen prüfen. Die
   [Messwerte von Abschluss-PR 5](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md)
   gelten für die damaligen Quellstände. Aus diesen Prüfungen folgt keine
   neue Messung für PR02.

Bei Fehlern den ersten Fehler mit Datei, Zeile und Modus, Xcode- und
Simulatorversion, `xcodebuild.log`, `observation.json` und vorhandene
Ergebnis-JSONs sichern. Im UI-Modus das erzeugte `TMC-UI-Ergebnis.zip`
verwenden. Bei fehlgeschlagener Installation den vollständigen Terminaltext
und die betroffenen relativen Pfade beilegen.
