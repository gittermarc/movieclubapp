# Empfehlungen 03/11 · Treffer gewichten und Vielfalt gezielt steuern

Stand 17.12.2026 auf dem gelieferten Projekt einschließlich PR02-FIX15.
Der Nutzer bestätigt den gezielten Nachlauf `fix15`. Die erneute
Gesamtabnahme und die native Prüfung des vorliegenden PRs bleiben offen.

## Änderungen

Der [Empfehlungsvertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md)
fixiert Rangfolge 1 und die Beispiele. `MovieRecommendationFixture`
verbindet die lokalen Profile aus `MovieTasteClubFixture` mit dem
öffentlichen Testbestand aus `MovieDiscoveryOriginFixture`. Die
Vergleichsmessung verwendet weiterhin ihre eigenen Daten.

- `MovieDiscoveryRecommendationPages` erfasst bei Dubletten die öffentlichen
  Varianten, bevor die Seite sie verwirft. `MovieDiscoveryTitleVariant`
  und `MovieDiscoveryResponse` erhalten sie über den vorhandenen Dateiweg.
  `MovieSearchMapper` bildet den bisherigen Schlüssel auch aus Einzelfeldern.
  Weder zusätzliche Anfragen noch eine neue Ablage sind erforderlich.
- `MovieDiscoveryMembershipIndex`, `MovieRecommendationSeeds`,
  `MovieDiscoveryCandidate` und `MovieRecommendationPool` trennen lokale
  Zulassung, gesicherte Quellzuordnung und öffentliche Kandidaten. Der
  Rechner startet mit dem ungefilterten Bestand des PR02-Ereignisses.
- `MovieRecommendationRanker` verwendet `MovieRecommendationFormula`
  und `MovieTasteResult.match`. `MovieRecommendationDiversity` vergibt
  die Plätze für beide Varianten von `MovieRecommendationMode`.
  `MovieRankedDiscovery` behält jeweils die erste gültige Darstellung.
  `MovieLocalCandidate` und `MovieRankedLocal` verwenden die lokale UUID.
- `MovieRecommendationReason` unterscheidet Quellen, zusätzliche
  Quellbeiträge, Merkmale, Änderungen durch Vielfalt und allgemeine
  Empfehlungen. `MovieRecommendationSource`, `MovieRecommendationMatch`,
  `MovieRecommendationFact`, `MovieRecommendationSignal` und
  `MovieRecommendationChange` enthalten die dazugehörigen Belege.

Die produktiven Aufrufer `MovieSearchCollection+DiscoveryInput`,
`MovieDiscoveryStoredResponse.value(for:)`, `MovieSearchViewModel+Recommendations`
und die Karten verwenden weiterhin den unveränderten Anzeigeweg.
PR04 übernimmt die Suche. Das lokale Ergebnis greift noch nicht in
Backlog oder Filmabendwahl ein. Die dortigen Zulassungsfilter und
Aktivierungsprüfungen bleiben Aufgabe der jeweiligen Hosts.

## Zuordnung der zusätzlichen Unit-Testmethoden

| Suite | Neu | Kontrollwerte und Fälle |
|---|---:|---|
| `MovieDiscoveryMembershipResolverTests` | 4 | Index gegen bisherigen Resolver, Titelvarianten derselben und verschiedener Seiten, abweichendes Jahr, lokale Schlüssel, Ausgangsfilm, Ausblendung, ältere Duplikate |
| `MovieDiscoveryResultFilterTests` | 3 | X/Y gegen Y/W aus identischen Rohseiten, erste Darstellung, Platz 13 mit 16/11 und fünf unveränderte allgemeine Reihen |
| `MovieDiscoveryOriginValidationTests` | 4 | Nur zusätzliche gültige Schlüssel, Rohbudget, fehlendes oder fehlerhaftes Zusatzfeld, Schreiben und erneutes Lesen ohne lokalen Titel |
| `MovieRecommendationProvenanceTests` | 6 | Sechs PR02-Belege, alte JSON-Datei, falscher Plan, erste gültige Position, Genre-Widerspruch, doppelte und fremde Zuordnung |
| `MovieRecommendationScoringTests` | 5 | 595/576 und 557/576, Wechsel der Zielgruppe, Text, Similar, Einzel-Fazit, Zustimmung und Widerspruch, unveränderte Punkte trotz Anbieter und TMDb-Wert |
| `MovieRecommendationDiversityTests` | 6 | Abstände 5/66, 1/38 und 7/143, Normal und Abwechslung, Mehrfachtreffer, homogene und leere Pools, Ausschluss vor Zählung |
| `MovieLocalRecommendationTests` | 3 | Negative, neutrale und fehlende Werte, gleiche externe ID, Regie und Besetzung derselben Person, 20 lokale Filme ohne TMDb-ID |

Die neuen Dateitests verwenden `DiscoveryOriginDiskFixture` mit
DataSafety-Prüfung, eigenem isoliertem Verzeichnis, fester Uhr und lokalen
Quellen. Der Rechenkern verwendet weder Zeit noch Systemlocale. Die
Genrezuordnung nutzt die bestehende feste POSIX-Normalisierung.
Projektdatei, Scheme, Testplan, Buildoptionen und UI-Tests bleiben gleich.

## Offene native Prüfung

1. Im Ordner mit `filmfreaks.xcodeproj` den Projektstarter
   `Tools/TMCSimulator/TEST.command` öffnen. `unit` und einen dedizierten
   iOS-Simulator wählen. Für die Vergleichbarkeit eignet sich der bisherige
   iPhone-17-Pro-Simulator mit iOS 26.5. Keine automatischen Tests auf
   einem physischen Gerät. DataSafety muss bereits beim Start aktiv sein.
2. In `Tests.xcresult` die sieben Suiten und die 31 zusätzlichen Methoden
   prüfen. Auch die fünf PR01-Suiten, `MovieDiscoveryServiceTests`,
   `MovieDiscoveryServiceProgressTests`, `MovieDiscoveryCacheKeyTests`,
   `MovieDiscoveryShelfLoaderTests`, `MovieDiscoveryProvenanceCacheTests`,
   `TMDbMetadataRepositoryCacheTests`, `MovieSearchViewModelTests` und
   `MovieRecommendationsPresentationTests` müssen weiter bestehen.
3. `DataSafetyHostedXCTestTests`, `DataSafetyIsolationTests` und
   `DataSafetyLiveServiceGuardTests` sowie `observation.json` prüfen.
   Kein Zugriff auf produktive Defaults, Dateien, CloudKit, TMDb oder
   Bildserver. Ein unlesbarer Sprachvergleich bleibt offen.
4. Debug und Release des Schemes `filmfreaks` für den Simulator auf neue
   Meldungen prüfen. Die UI-Gesamtregression mit `full` kann später
   gemeinsam durchgeführt werden. Bestehende iPad-Nachweise und
   [Messmatrix](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md) separat führen.

Die lokal möglichen Prüfungen, der genaue Simulatorweg und die benötigten
Fehlerberichte stehen in `PRUEFPROTOKOLL.md` im Lieferpaket. Installation,
Sicherung und manuelle Rücknahme beschreibt `INSTALLATION.md`.
