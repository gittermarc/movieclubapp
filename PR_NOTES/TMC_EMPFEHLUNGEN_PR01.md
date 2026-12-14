# TMC-Empfehlungen 01/11 · Geschmack aus gespeicherten Bewertungen

14.12.2026 · Roadmap 7 · Projekt, App, Scheme und Target `filmfreaks`

Diese Änderung liefert die lokale Berechnung mit nachprüfbaren Filmbelegen.
Sie lässt die vorhandenen Discovery-Quellen, die Reihenfolge und die Karten
unverändert. Der [fachliche Vertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md)
enthält die Formel, eine vollständige Beispielrechnung und die späteren Anschlüsse.

## Änderungen und native Testzuordnung

| Typen | Prüfung in `filmfreaksTests/Recommendations` |
|---|---|
| `MovieTasteSource`, `MovieTasteScope` | `MovieTasteStoreTests` (2) prüft den bestehenden Offline-Journalweg, Speichern und Löschen vor Übertragung, A → B → A, getrennte Aktivierungen und gesperrte Datenstände. |
| `MovieTasteInput`, `MovieTasteFilm` | `MovieTasteSourceTests` (3) prüft Fremdgruppe, Listenüberschneidung, Doppel-UUIDs, die lokale Gruppe, gleiche externe Film-ID und von Anzeige und Text unabhängige Ergebnisse. |
| `MovieTasteReviewerIndex`, `MovieTasteContribution`, `MovieTasteOwnership`, `MovieTasteScoreSource` | `MovieTasteOwnershipTests` (5) prüft Namenswechsel, ausgeschlossene Namensvetter, Unicode-Schreibweisen, fremde und synthetische IDs, Zeitstempel und Text. |
| `MovieTasteCalculator`, `MovieTasteAudience`, `MovieTasteProfileBuilder`, `MovieTasteProfile`, `MovieTasteFilmEvidence`, `MovieTasteCriterionEvidence` | `MovieTasteCalculatorTests` (4) prüft Zwischenwerte, persönliche und gemeinsame Ergebnisse, Fazit und Kriterien, unbekanntes Datum sowie vollständige, einzelne und leere Auswahl. |
| `MovieTasteFeature`, `MovieTasteRole`, `MovieTasteAffinity`, `MovieTasteHeuristic`, `MovieTasteResult`, `MovieTasteConsensus` | `MovieTasteFeatureTests` (5) prüft doppelte und fehlende Merkmale, exakte Ersatzgenres, korrelierte Treffer, zurückhaltende Einzelbelege, Widerspruch und Abdeckung. |

`MovieTasteClubFixture` nutzt feste IDs und eine feste Zeit. Der Storetest
nutzt `MovieRatingIntegrationFixture` mit eigener temporärer Ablage, lokalen
Defaults, kontrollierter Uhr, getrenntem Transport und deaktiviertem Netz.
Die Isolation muss bereits beim Teststart gelten. Der Genrehelfer verwendet
seine feste POSIX-Locale. Keine Abhängigkeit von der Gerätesprache.

Die einzige Änderung in bestehendem Swift-Code ist die Kennzeichnung des
reinen Helfers `StableID` als `nonisolated` in `CloudKitUserStore.swift`.
Sein Algorithmus ist bytegleich. Der Rechner führt keine CloudKit-Operation
aus. Die synchronisierten Xcode-Ordner nehmen die Swift-Dateien automatisch
auf. Projekt, Signing, Deployment, Schema, Datenformate, Testplan, Assertions,
Timeouts und Sprachvorgaben bleiben unverändert.

## Auf dem Mac noch offen

1. In Xcode einen eigenen iOS-Simulator verwenden. Debug und Release des
   Schemes `filmfreaks` für den Simulator bauen und auf neue Warnungen prüfen.
   Keine automatisierten Tests auf einem physischen Gerät starten.
2. Im Projektordner `Tools/TMCSimulator/TEST.command` starten. Mit `quick`
   beginnen und im nächsten Lauf `unit` auf demselben Simulator wählen. Der
   Kurzlauf deckt die acht bisherigen Gruppen ab. Der Unit-Lauf enthält die
   fünf neuen Suiten und die bestehenden Referenzen. In `Tests.xcresult` die
   Ausführung aller 19 neuen Methoden prüfen.
3. Die Isolation mit `DataSafetyHostedXCTestTests`, `DataSafetyIsolationTests`
   und `DataSafetyLiveServiceGuardTests` kontrollieren. Die Liveumgebung bleibt
   gesperrt. Für die Bewertungsgrundlage zusätzlich
   `OwnMovieRatingResolverTests`, `RatingCalculationTests`,
   `StatsSnapshotParityTests`, `StatsMissingNumericRatingTests`,
   `MovieRatingCloudMergeTests` und `MovieDiscoverySeedBuilderTests` prüfen.
   `MovieJournalBaselineTests` und `OptionalCastBatchTests` schützen die
   weiteren Optimierungen aus Abschluss-PR 5.
4. Für die UI-Regression `ui` mit allen 14 FIX10-Fällen durchführen.
   `full` deckt beide vollständigen Targets ab. Die gesonderte
   [Vergleichsmessung](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md) bleibt ein eigener
   Nachweis. Die Datenversion 1 und der separate Scrolllauf bleiben erhalten.
5. Je Lauf `observation.json` prüfen. Bei Sprachwechsel oder Zugriffsmeldungen
   den Lauf klären. Ein nicht lesbarer Sprachvergleich bleibt offen.
   Bei einem Fehler Modus, Simulator, Xcode- und iOS-Version, erste
   Fehlermeldung samt Datei und Zeile sowie `xcodebuild.log`,
   `observation.json` und die vorhandenen Ergebnis-JSONs zurückgeben.
   Für den UI-Lauf das erzeugte `TMC-UI-Ergebnis.zip` verwenden.

Die tatsächlich lokal ausgeführten Prüfungen und die Befehle für den
Simulator stehen im mitgelieferten `PRUEFPROTOKOLL.md`. Für die Rücknahme
gilt `INSTALLATION.md` im selben Paket.
