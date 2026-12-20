# TMC-EXPORT-PR04/08 · Eine CSV mit zwei Trennzeichen

20.12.2026 · filmfreaks · Implementiert · Native Unit-Abnahme offen

## Produktive Anschlüsse

`CollectionExportCSV.encode(_:separator:byteLimit:)` erhält genau das `CollectionExportDocument`, das auch `CollectionExportJSON.encode(_:byteLimit:)` verarbeitet. PR01 erfasst den lokalen Bestand, PR02 liefert Reihenfolge, Schlüssel, Zuordnung, Zeitangaben und Freigaben. Der CSV-Schreiber liest keine Stores, Entwürfe oder Caches. Es gibt keinen erneuten Abgleich mit Profilen, Jahresregeln oder dem Merge. Kein neuer Aufruf aus einer View oder dem App-Start.

| Datei oder Typ | Verantwortung |
| --- | --- |
| `CollectionExportFile` | Gemeinsames Ergebnis mit Format `csv` und Vorschlag `Sammlung.csv`. Weiterhin 32 MiB Standardlimit. Eigener Fehler `unsupportedCSVText` mit deutschem Hinweis auf JSON. |
| `CollectionExportV1` | Die bisherigen Konsistenzprüfungen von PR03 werden von beiden Formaten aufgerufen. Sie treffen keine neue Auswahl. |
| `CollectionExportJSON`, `CollectionExportJSONFilm` und `CollectionExportJSONValues` | Unveränderte Feldreihenfolge und Werte der JSON-Datei. Ausschließlich bei Verwendung für eine CSV-Listenzelle verdoppelt der JSON-Textschreiber zusätzlich die ASCII-Doppelanführungszeichen. |
| `CollectionExportCSV` | Expliziter Dialekt, BOM, Kopfzeile, Datenzeilen und CRLF. Ausgabe über die unveränderte Zähl- und Schreibfolge von `CollectionExportBytes.build`. |
| `CollectionExportCSVColumn` | Feste 35 Spalten in Deklarationsreihenfolge. Jede Spalte erhält ihren Wert über eine vollständige Fallunterscheidung. |
| `CollectionExportCSVValues` und `CollectionExportCSVText` | Textkennzeichnung, Anführungszeichen, Zahl, Wahrheitswert, Datum und kompakte JSON-Namenslisten. Prüfung der Texte auf nicht übertragbare Steuerzeichen. |

## Entscheidungen

- Komma und Semikolon sind zwei ausdrückliche Aufrufwerte. Jede ausgegebene Datei hat dieselbe neutrale Endung. Es gibt keine automatische Dialekterkennung und keine zusätzliche Trennzeichenzeile.
- Die Dateigrenze zählt jedes ausgegebene Byte einschließlich der wiederholten Filmteile und der Maskierungen. Erst nach erfolgreichem Zählen wird die Dateilänge reserviert. Der zusätzliche Schreibpuffer bleibt auf 4.096 Bytes begrenzt. Es entsteht keine zweite vollständige Textdatei im Speicher.
- Beim Prüfen eines Textes begrenzt die noch mögliche Bytezahl bereits den Durchlauf über die Unicode-Skalare. Jeder Skalar benötigt mindestens ein Ausgabebyte. Die tatsächliche Abrechnung erfolgt beim Schreiben. Die Textprüfung kontrolliert den Task spätestens nach 4.096 weiteren Skalaren, der gemeinsame Schreiber nach 4.096 Bytes und vor der Veröffentlichung.
- Das Präfix `TMC_TEXT|` ist umkehrbar. Der Vergleich erfolgt auf UTF-8-Bytes, damit kombinierende Zeichen unmittelbar hinter dem Präfix keine Kollision verursachen. Die Originaldaten bleiben unverändert. Zahlen erhalten keine Textmarkierung. In Listen schützen JSON-Klammern und CSV-Quoting die gesamte Zelle. Die enthaltenen Zeichenfolgen bleiben erhalten.
- Bereits eine ungeeignete Steuersequenz in einem freigegebenen Namen, Listeneintrag oder Kommentar verwirft die gesamte Ausgabe. Die Fehlermeldung enthält keinen Nutztext. JSON bleibt für solche Texte verfügbar. Der [Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md#csv-v1) erklärt die Umkehrung und die Grenzen beim Import durch Tabellenprogramme.

## Testzuordnung

Nur Simulator. Die bestehende DataSafety-Grenze der Store-Hilfen bleibt erhalten. Die unabhängige CSV-Leseseite liegt vollständig im Testtarget. Sie erkennt BOM und ASCII-Quotes, liest logische Datensätze über eingebettete Umbrüche hinweg, vergleicht alle Feldnamen, rekonstruiert Film- und Beitragsbeziehungen und prüft die wiederholten Filmfelder auch per UTF-8. Listenzellen werden über JSONSerialization gelesen. Die separate JSON-Leseseite aus PR03 bleibt unverändert.

| Suite | Methoden | Fälle | Schwerpunkte |
| --- | ---: | ---: | --- |
| `CollectionExportCSVReaderTests` | 3 | 3 | Handgeschriebene Zeile, falsche Kopfzeile, doppelte BOM, Feldzahl, Umbrüche, Typen, Listen und widersprüchliche Wiederholungen |
| `CollectionExportCSVParityTests` | 4 | 8 | Beide Dialekte, 19-Positionen-Referenz, Backlog-Varianten, Mehrfach-ID, leere Altzeilen, 13 Auswahlen mit je acht Freigabekombinationen und unveränderter Store |
| `CollectionExportCSVTextTests` | 6 | 12 | Formelanfänge, unsichtbare Zeichen, Präfixkollision, Leerwert und fehlender Wert, eingebettete Trennzeichen, Anführungszeichen, CR, LF, CRLF, Emoji, negative Zahlen, 0, JSON-Listen und Steuerzeichen |
| `CollectionExportCSVFileTests` | 3 | 6 | Bytegenaue Referenz, erneute identische Ausgabe, leere Eingabe, Rückvergleich mit der 712-Byte-JSON-Referenz, ungültige Projektionen und Fehlerhinweis |
| `CollectionExportCSVLimitTests` | 3 | 5 | Langer mehrzeiliger Text mit vier wiederholten Spalten, exakte Dateigrenze, ein Byte zu wenig, Task-Abbruch vor dem Einstieg und in beiden Durchläufen |
| PR04 gesamt | 19 | 34 | 15 parametrisierte Methoden mit je zwei Varianten und vier einfache Methoden |

Die 208 Dokumentvergleiche der Feldmatrix laufen innerhalb der zwei Dialektvarianten. Der Formelanlauftest prüft je Dialekt sechs unterschiedliche Vorläufe mit elf Startzeichen in fünf Textspalten. Die Kontrolltests decken die 62 abgewiesenen C0-, DEL- und C1-Werte und vier zusätzliche Listenfälle ab. Jeder abgelehnte Nutztext muss über JSON weiterhin darstellbar sein.

### Handgezählte Sollwerte

`YearInReviewHistory.watched`, `members` und `now` in UTC bleiben unverändert. Bei den zehn gesehenen Filmen haben neun Beiträge. A hat neun, B sieben und C drei. Insgesamt 19 Positionen mit 16 Fazits, einem reinen Kriterienbeitrag und zwei reinen Texten. Fünf 2026 datierte Filme enthalten elf Zeilen mit Bewertungen. Die bereinigten zehn Beiträge des Rückblicks bleiben auf den Rückblick beschränkt.

„Brücke“ enthält A mit 8, B mit Action und Musik je 3 und C mit „Nur Text“. „Nebel“ behält A mit 9 und A mit „Noch einmal sehen“. „Licht“ ergibt nur eine Filmzeile. „Ohne Datum“ bleibt mit B 4 undatiert. „Eis“ behält den 31.12.2025 trotz Änderung am 02.01.2026.

| Auswahl | Filme | rating | movie | Datenzeilen ohne Kopf |
| --- | ---: | ---: | ---: | ---: |
| Gesehen, alle | 10 | 19 | 1 | 20 |
| Beide Listen, alle einschließlich Backlog | 12 | 20 | 2 | 22 |
| Beide Listen, alle ohne Backlog-Bewertungen | 12 | 19 | 3 | 22 |
| Beide Listen, nur Filme | 12 | 0 | 12 | 12 |
| Beide Listen, nur A einschließlich Backlog | 12 | 9 | 4 | 13 |

In jeder Variante kommt eine Kopfzeile hinzu. Bei voller Freigabe endet die Ausgabe mit dem früheren Mitglied „Ehemalig“ ohne Profilkürzel. Die beiden Varianten mit 22 Zeilen unterscheiden sich in der Zusammensetzung. Daher zählt die Kontrolle zusätzlich Zeilentyp, Schlüssel und Inhalt.

### Sollgrößen beider Dialekte

- BOM und Kopfzeile mit CRLF belegen 394 Bytes. Die synthetische PR03-Referenz ergänzt genau 305 Bytes. Insgesamt sind es 699 Bytes.
- Der Langtextfall enthält zwei Beiträge zu einem Film. Titel, Jahr, Ort und Kommentar tragen je Datensatz denselben Text. Mit 200 festen Bytes je Zeile, acht markierten Textfeldern und 16.385 Wiederholungen zu je elf Ausgabebytes ergeben sich `394 + 2 × 200 + 8 × (10 + 16.385 × 11) = 1.442.754` Bytes.
- Für jede Größe muss das exakte Limit genügen und ein um ein Byte kleineres Limit die gesamte Datei verweigern. Es handelt sich um synthetische Unit-Fälle. Eine Messreihe gehört nicht zu diesem PR.

## Offene Prüfungen

Ein isolierter iPhone-Simulatorlauf mit DataSafety im Debug-Unit-Target. Alle Export-Suites, `RatingCalculationTests`, `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests` mit Einzelkennungen und Parameterfällen im vollständigen Testbaum kontrollieren. [Statisches Soll und Kriterien](../SERIES_ACCEPTANCE.md). Native Kompilierung, Warnungsdifferenz und tatsächliche Ausführung sind offen. Auslassungen, Wiederholungen, Fehler und Neustarts prüfen. Sprachreihenfolge und CFPreferences gesondert bewerten. Kein Gerätestart oder echtes Tabellenprogramm.

## Folgearbeiten

PR05 bindet Dateiformat und gewähltes Trennzeichen an denselben fenstergebundenen Auftrag wie Auswahl, Prüfung und fertige Bytes. Vor einer weiteren Verwendung sind die ursprünglichen Aktivierungen und der Zugriff erneut zu bestätigen. Bei null Filmen keine leere Datei anbieten. PR06 und PR07 ergänzen Bedienung und Übergabe. PR08 prüft den vollständigen Ablauf. Frühere Abnahmen bleiben erhalten.
