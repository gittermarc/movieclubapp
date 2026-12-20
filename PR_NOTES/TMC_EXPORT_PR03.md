# TMC-EXPORT-PR03/08 · Versionierte JSON-Ausgabe

20.12.2026 · filmfreaks · Implementiert · Native Unit-Abnahme offen

## Produktive Anschlüsse

`CollectionExportSource.capture` und `validated()` aus PR01 bleiben die Lesegrenze. `CollectionExportProjector.project(_:options:time:)` aus PR02 entscheidet, welche Filme, Beiträge und persönlichen Felder im Dokument stehen. Der Aufrufer übergibt ausschließlich `projection.document` an `CollectionExportJSON.encode(_:byteLimit:)`. Das Ergebnis ist eine vollständige `CollectionExportFile` im Speicher mit dem Vorschlag `Sammlung.json`. Der Aufrufer muss nach der asynchronen Arbeit den ursprünglichen Zugriff erneut prüfen.

| Bestehender Weg | Entscheidung für v1 |
| --- | --- |
| `Movie.encode(to:)` | Enthält unter anderem interne IDs, Personen- und Gruppendaten, Posterpfad und technische Felder. Optionale Werte können über `encodeIfPresent` fehlen. Die JSON-Ausgabe hat eine eigene geschlossene Feldliste mit explizitem `null`. |
| `Movie.init(from:)` | Kann unlesbare Bewertungen bereits als leere Liste veröffentlichen und frühere Besetzungen mit lokalen IDs versehen. Es gilt der veröffentlichte Bestand. Der Schreiber lädt weder alte Dateien noch frühere Einzelstände nach. |
| `Rating.scores` und `RatingCriterion.rawValue` | Das Dictionary mit Enum-Schlüsseln und deutschen Anzeigenamen ist kein stabiles Austauschformat. Sieben fest zugeordnete englische Felder erhalten fehlende, nullwertige und historische Zahlen. |
| `PersistenceManager` | Die gruppenbezogenen Cachewege verwenden JSONEncoder und JSONDecoder mit `deferredToDate`, Checkpoints und verzögerten Schreibvorgängen. Die Exportdatei kennt nur die bereits formatierten Zeitwerte. Die Cachewege bleiben unverändert. |
| `MovieRatingCloudMerge` und Filmdetail | Keine erneute Zusammenführung, Sortierung oder Freigabe zur Bearbeitung. Die Einzelpositionen stammen aus der PR02-Projektion. |

## Entscheidungen und Grenzen

Vier neue Produktionsdateien trennen Dateigrenze, Wurzel und Auswahl, Film und Bewertung sowie skalare JSON-Werte. Die Deklarationsfolge in der [Schemabeschreibung](../Contracts/COLLECTION_EXPORT_CONTRACT.md#json-v1) ist die feste Schreibfolge. Eingaben werden weder zur Formatierung an einen Cache-Encoder gegeben noch als Gesamttext zusammengesetzt.

Die gemeinsame Bytegrenze führt dieselbe reine Schreibfunktion zweimal aus. Zuerst wird ohne Dateipuffer gezählt. Danach wird genau die festgestellte Dateilänge angefordert. Das Budget wird vor jedem Byte geprüft. Beide Durchläufe kontrollieren den Task vor und zwischen den Durchläufen, je Film und Beitrag sowie nach je 4.096 Bytes. Auch vor der Rückgabe wird ein Abbruch geprüft. Eine abweichende zweite Länge, eine widersprüchliche Freigabe und ein interner Fehler beenden den Vorgang. Nur der abgeschlossene Wert verlässt den Schreiber.

Der Schreiber kontrolliert die äußere Zeitform. Die fachliche Ermittlung von Zeit, Sichtungstag, Profilzuordnung und Freigaben verbleibt in PR02. Es gibt keine allgemeine Eingabe fremder Dokumente, keine Importfunktion und keine personenbezogenen Angaben im Fehler. Die unabhängige Leseseite liegt ausschließlich im Simulator-Testtarget.

## Bytebudget

Das Standardlimit ist mit **32 MiB** auf 33.554.432 kodierte Bytes festgelegt und pro Aufruf veränderbar. Ausgangspunkt sind `Testing/Performance/Data/PerformanceCollection.swift` und `PerformanceCollection+Generator.swift`, Rezept v1. Der Fall 5.000 enthält 4.000 gesehene und 1.000 vorgemerkte Filme. 800 der gesehenen Filme sind undatiert. Der Export erfasst auch diese Positionen.

Bei sechs Profilen erzeugt `index % 7` für die Indizes 0 bis 3.999 genau 571 vollständige Siebenergruppen und die Restwerte 0, 1, 2. Damit ergeben sich `571 × 21 + 3 = 11.994` Einzelbeiträge. Das Rezept enthält zwei Genres, eine Regie und vier Darstellende je Film. Die längeren synthetischen Titel und Kommentare bleiben jeweils unter 100 UTF-8-Bytes. Die Ansätze enthalten großzügigen Platz für die festen Schlüssel, Satzzeichen und Datenwerte.

| Rechenposten | Anzahl | Angesetzte Bytes je Einheit | Bytes |
| --- | ---: | ---: | ---: |
| Dokument und Auswahl | 1 | 1.024 | 1.024 |
| Film ohne Beitragsinhalt | 5.000 | 1.024 | 5.120.000 |
| Einzelbeitrag | 11.994 | 512 | 6.140.928 |
| Summe | | | 11.261.952 |

Die statische Abschätzung von rund 10,74 MiB lässt knapp den Faktor drei bis zum Standardlimit. Die Ansätze sind keine Einzelgrenzen oder Messergebnisse. Für tatsächliche Daten entscheiden ausschließlich die kodierten Bytes einschließlich Maskierungen. Ein größerer Freitext kann das Budget aufbrauchen. Die Grenze garantiert keine bestimmte RAM-Belegung. Es wurde keine Messreihe gestartet.

## Testzuordnung

| Suite im Simulator | Methoden | Fälle | Nachweis |
| --- | ---: | ---: | --- |
| `CollectionExportJSONFileTests` | 6 | 6 | Bytegleiche 712-Byte-Referenz, Metadaten, leerer Club, exaktes und unterschrittenes Limit, grenzüberschreitende Mehrbytezeichen, Schema-, Zeit- und Freigabefehler, Abbruch vor Eintritt |
| `CollectionExportBytesTests` | 5 | 6 | Abbruch beim Zählen und Schreiben eines langen Texts und nach dem letzten Byte. Übergröße vor Reservierung, abweichende zweite Länge, Kodierfehler nach mehreren Blöcken |
| `CollectionExportJSONReaderTests` | 3 | 3 | Unabhängige JSONSerialization-Leseseite, geschlossene Schlüssel, Typen einschließlich CFBoolean, Pflichtfelder, ungültige Form, BOM und zusätzlicher JSON-Wert |
| `CollectionExportJSONFieldTests` | 4 | 12 | Neun Parameterpaare mit je drei Entscheidungen und acht Feldkombinationen, private Testwerte, leere Zeile, 0, Leerlisten, Unicode, alle C0-Steuerzeichen, Formelanfänge und Ortszeit um Mitternacht und Sommerzeitwechsel |
| `CollectionExportJSONHistoryTests` | 3 | 3 | Handgeschriebene vollständige 19-Zeilen-Referenz, feste Uhr, identische Bytes, Backlog-Auswahl, unveränderte Stores, Discovery, isolierte Defaults und absichtlich abweichende Cachedateien |
| PR03 | 21 | 30 | Die 216 Kombinationen der Feldmatrix sind in den Parameterfällen enthalten. |

Die Matrix verlangt 184 gültige Dateien und 32 Ablehnungen vor dem Schreiber wegen fehlender Backlog-Entscheidung. Das kompakte Beispiel wird bytegenau verglichen. Der davon unabhängige Leser prüft auf allen Ebenen Feldmengen, Typen und Werte. Die historischen Vergleichswerte sind von Hand vorgegeben.

`YearInReviewHistory.watched` mit `members` und `now` in UTC bleibt unverändert. Zehn Filme, neun davon mit 19 Beiträgen. A neun, B sieben, C drei. 16 Fazits, ein reiner Kriterienbeitrag, zwei reine Texte. Die fünf 2026 datierten Filme behalten elf Positionen. Bei „Brücke“ bleiben A 8, B mit Action und Musik je 3 und C mit „Nur Text“. „Nebel“ behält A mit 9 und A mit „Noch einmal sehen“. „Licht“ bleibt leer, „Ohne Datum“ undatiert mit B 4, „Eis“ im Dezember trotz Änderung im Januar. Mit „Matinee“ und „Nachspiel“ ergeben sich zwölf Filme mit 20, 19, 0 oder 9 Beiträgen für alle einschließlich Backlog, alle ohne Backlog-Bewertungen, nur Filme oder nur A.

## Offene Prüfungen

Ein vollständiger isolierter Debug-Unit-Lauf auf einem geprüften iPhone-Simulator mit DataSafety. Alle PR01–03-Suites, `MovieWatchedDateContextTests`, `RatingCalculationTests`, `MovieRatingCloudMergeTests`, `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests` im selben Testbaum prüfen. [Statisches Soll und Kriterien](../SERIES_ACCEPTANCE.md). Native Typprüfung, Compilerwarnungen, Laufzeitverhalten, Auslassungen, Parameter, Wiederholungen und Neustarts stehen aus. Sprachreihenfolge und CFPreferences gesondert beurteilen. Keine Bewertung älterer Abnahmen anhand dieser neuen Sollzahlen.

## Folgearbeiten

PR04 ergänzt CSV an derselben Dateigrenze. PR05 verbindet Auftrag, Gültigkeit, Abbruch, Datei und Vorschau. Einstellungen und ausdrückliche Übergabe folgen in PR06 und PR07. PR08 prüft den vollständigen Ablauf. Dieser Stand startet keine UI, Speicherung, Freigabe, Netzwerkabfrage oder Messung.
