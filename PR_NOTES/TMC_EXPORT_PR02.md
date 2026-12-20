# TMC-EXPORT-PR02/08 · Alle Einzelbewertungen und persönliche Optionen

20.12.2026 · filmfreaks · Implementiert · Native Unit-Abnahme offen

## Produktive Anschlüsse

Die vier PR01-Quelldateien und die Revision im `UserStore` bleiben bestehen. Die Projektion übernimmt `CollectionExportInventory` nach `CollectionExportSource.capture` und `validated()`. Der Aufrufer hält den ursprünglichen Kontext und die für einen Auftrag festgelegten Zeitangaben. Erst nach gültiger Auswahl liefert `CollectionExportProjector.project(_:options:time:)` gemeinsam das Dokument und die internen Hinweise. Bei Unterbrechungen ist der Ursprungsstand vor einer weiteren Verwendung erneut zu prüfen.

| Bestehender Anschluss | Konsequenz für den Export |
| --- | --- |
| `Movie`, `Rating` und `RatingCriterion` | Jede freigegebene Position bleibt erhalten. Optionale Werte, die sieben Kriterien, leere Werte und lokale Namen werden explizit übertragen. |
| `MovieDetailView+Content`, `MovieDetailView+Ratings`, `MovieDetailRatingAccessView` und `MovieRatingPresentation.orderedRatings` | Die Detailzahl bezieht sich auf das veröffentlichte Array. Die Anzeigesortierung ändert die Exportreihenfolge nicht. |
| `MovieRatingEligibility` und `MovieDetailRatingsLockedCardView` | Die bestehende Sperre im Backlog bleibt bestehen. Eine bewusste Auswahl bereits gespeicherter Beiträge erteilt kein Bearbeitungsrecht. |
| `MovieStore+Mutations` mit `normalizedRating` und `mergeRatings` sowie `MovieRatingCloudMerge` | Bereits vor der Veröffentlichung können Schlüssel erzeugt oder Fassungen ersetzt sein. Der Export übernimmt das Ergebnis einmalig. |
| `MovieTasteReviewerIndex`, `StableID` und `OwnMovieRatingResolver` | Vollständigen Kader und Film prüfen. Direkte Positionen niemals auf den jüngsten Beitrag reduzieren. Ohne direkte Zuordnung nur eindeutige historische Namen ohne Entwurfs-Baseline zulassen. |
| `RatingCalculation` und Jahresrückblick | Keine Ersatznote, Aggregation, Jahresauswahl oder Bereinigung pro Person. |

## Entscheidungen

- Die neue Auswahl öffnet beide Listen mit `none` und ohne Zusatzfelder. Die Entscheidung für Backlog-Bewertungen erlischt beim Wechsel der Listen oder des Bewertungsumfangs. Der Wechsel zwischen eigenen und allen Beiträgen löscht zusätzlich Namens- und Kommentarfreigabe. Ausschließlich Backlog mit ausgelassenen Bewertungen ergibt sichtbar nur Filme.
- Ohne Freigabe keine Zählung oder Zuordnungswarnung aus verdeckten Beiträgen. Nur effektives `mine` prüft die gewählte Mitglieds-UUID. `all` funktioniert auch ohne Kader. Mehrdeutiges bleibt dort als eigene Position mit `profileKey` gleich `nil` enthalten.
- Die Zuordnung arbeitet nach Arrayposition. Erkennbare synthetische UUIDs benötigen eine eindeutige Namensbestätigung desselben Profils. Fremde UUIDs werden keiner anderen Person zugeschlagen. Ein historischer Name ohne passenden heutigen Nachweis bleibt unzugeordnet. Die Grenzen der Erkennbarkeit beschreibt der [Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md).
- `CollectionExportDocument` enthält ausschließlich die Positivliste v1. Die fortlaufenden Schlüssel beginnen je Auftrag neu. Die Kürzel garantieren keine Anonymität. `CollectionExportReview` enthält nur interne Zähler und Hinweise. Beide Werte sind unveränderlich.
- Der Kalender ist gregorianisch. `exportedAt`, Zeitzone, Kalender und Locale werden vor der Berechnung übergeben. Die Zeitdarstellung verwendet ASCII-Ziffern. Eine Rundung verschiebt den Zeitpunkt nicht in eine neue Sekunde. Eine lokale Sichtung ist unabhängig vom Änderungsdatum.

## Nachweise im Unit-Target

Alle neuen Tests liegen hinter `targetEnvironment(simulator)`. Die Store-Fälle verwenden die vorhandenen DataSafety-Prüfungen mit isolierten Ressourcen, synthetischer Discovery oder dem Offline-Testtransport. Kein Zugriff auf produktive Dienste. Die folgenden Werte sind Sollwerte.

| Suite | Methoden | Fälle | Schwerpunkte |
| --- | ---: | ---: | --- |
| `CollectionExportOptionsTests` | 4 | 12 | Start, Wechsel, Verwerfen von Freigaben, neun Parameterpaare mit je drei Entscheidungen und acht Feldkombinationen |
| `CollectionExportScopeTests` | 4 | 4 | 13 wirksame oder normalisierte Kombinationen, leere Listen, fehlende Profile, verdeckte Beiträge, eindeutige und unklare eigene Backlog-Zeilen |
| `CollectionExportProjectionTests` | 3 | 3 | Unveränderte Historie, Quellfolge, alle Feldfreigaben, entfernte Mitglieder, neue Nummerierung |
| `CollectionExportOwnershipTests` | 8 | 11 | Gleiche Namen und IDs, Umbenennung, direkte und historische Beiträge, synthetische und fremde UUIDs, gekreuzte Unicode-Schreibweisen, lokale und benannte Gruppen |
| `CollectionExportFieldTests` | 6 | 6 | Handgeschriebenes Gesamtdokument, Feldmengen, private Testwerte, leere und fehlende Werte, historische Zahlen, Originalbytes, Winter- und Sommerzeit, Mitternacht und Zeiten vor 1970 |
| `CollectionExportSubmissionTests` | 1 | 2 | Ersetzen, abgelehnte Änderung und Löschung, angenommene Löschung, lokale Speicherung und ausstehender Sync |
| PR02 gesamt | 26 | 38 | Die 216 Kombinationen der Optionsmatrix liegen innerhalb der Parameterfälle. |

### Unabhängige Sollwerte

`YearInReviewHistory.watched`, `members` und `now` werden unverändert mit UTC verwendet. Zehn Filme, neun davon mit Beiträgen, 19 Arraypositionen. A hat neun, B sieben und C drei. Es gibt 16 Fazits, einen reinen Kriterienbeitrag und zwei reine Texte. Allein die fünf 2026 datierten Filme ergeben elf Positionen gegenüber zehn bereinigten Beiträgen im Rückblick.

„Nebel“ enthält A mit 9 und A mit „Noch einmal sehen“. „Brücke“ enthält A mit 8, B mit Action und Musik je 3 sowie C mit „Nur Text“. „Licht“ bleibt leer. „Ohne Datum“ bleibt undatiert mit B 4. „Eis“ behält den 31.12.2025 trotz Änderung am 02.01.2026.

| Beide Listen mit „Matinee“ und „Nachspiel“ | Filme | Filme mit Beiträgen | Beiträge |
| --- | ---: | ---: | ---: |
| Alle, Backlog einschließen | 12 | 10 | 20 |
| Alle, Backlog auslassen | 12 | 9 | 19 |
| Nur Filme | 12 | 0 | 0 |
| Nur A, Backlog einschließen oder auslassen | 12 | 8 | 9 |

## Offene Prüfungen

Ein isolierter Unit-Lauf auf einem geprüften iPhone-Simulator. Alle zwölf Export-Suites, `MovieTasteOwnershipTests`, `OwnMovieRatingResolverTests`, `MovieRatingEligibilityTests`, `MovieRatingStoreEligibilityTests`, `RatingCalculationTests`, `MovieWatchedDateContextTests`, `YearInReviewSourceTests`, `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests` im selben vollständigen Testbaum prüfen. Für Sollzahlen und Abnahme gilt die [Serienabnahme](../SERIES_ACCEPTANCE.md). Build, Warnungsdifferenz, Einzelresultate und Beobachtungen zu Runner, Sprachreihenfolge und CFPreferences sind offen. Keine Neubewertung früherer Abnahmen.

## Folgearbeiten

PR03 und PR04 lesen ausschließlich das Dokument für JSON und CSV. PR05 bindet Auftrag, Beobachtung, Abbruch, Datei und Vorschau zusammen. Bedienung und Übergabe folgen in PR06 und PR07. PR08 prüft den vollständigen Ablauf. Keine neuen Netzwerkabrufe, Änderungen der Domainmodelle, des Testplans oder der Projektkonfiguration in PR02.
