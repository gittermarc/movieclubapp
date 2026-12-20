# Export PR04/08 · FIX01 · Führendes U+FEFF erhalten

## Befund am 20.12.2026

Im ersten PR04-Unit-Lauf scheiterte ausschließlich `CollectionExportCSVTextTests.formulaStartsRemainProtectedAfterInvisibleLeadingCharacters(separator:)`. Bei Komma und Semikolon betraf es jeweils elf Formelanläufe hinter U+FEFF. Die 44 Meldungen stammen aus zwei Vergleichen je Eingabe. In Titel, Jahr, Sichtungsort, Name und Kommentar der JSON-Referenz fehlte das erste U+FEFF. Die Kommentarprüfung zeigte jeweils drei Bytes zu wenig. Die identischen CSV-Prüfungen bestanden.

Der JSON-Schreiber lässt die UTF-8-Folge `EF BB BF` im String unverändert. Der bisherige Testleser verwendet `JSONSerialization`, das dieses Zeichen am Anfang eines einzelnen Textes verlieren kann. Das Verhalten ist für die rohe und die maskierte Schreibweise dokumentiert ([Swift Foundation, Issue 300](https://github.com/swiftlang/swift-foundation/issues/300)). Eine BOM vor dem gesamten JSON-Dokument bleibt unzulässig.

## Änderung im Simulator-Testtarget

`CollectionExportJSONTestParser` liest JSON-Dokumente und kompakte Listen in CSV-Zellen. Bei möglichem U+FEFF oder einem Unicode-Escape setzt er in einer Arbeitskopie direkt hinter jedes öffnende String-Anführungszeichen ein ASCII-Zeichen. Er beachtet maskierte Anführungszeichen und Backslashes. Nach dem Parsen prüft und entfernt er genau dieses eine Byte bei jedem Schlüssel und Textwert. Damit bleiben auch leere Werte, ein gleichlautendes Originalpräfix und kombinierende Zeichen erhalten. Die erwarteten Werte aus den Tests gehen an keiner Stelle in den Leser ein.

Foundation überprüft weiter die JSON-Struktur und liefert die ursprünglichen Zahlen, Wahrheitswerte und Nullwerte. Die bestehenden Feld-, Typ-, Datums- und Schlüsselprüfungen bleiben aktiv. Kompakte Listen verbieten weiterhin Leerraum außerhalb der Strings. Dateiformat, Bytebudget, CSV-Formelschutz, App-Code und bisherige Testmethoden sind unverändert.

## Neue Nachweise

| Methode in CollectionExportJSONBOMTests | Prüfkriterium |
| --- | --- |
| `leadingMarkIsContentInTheExactJSONBytes` | Vollständiger Vergleich mit handgeschriebenen JSON-Bytes, genaues Limit und ein Byte darunter. U+FEFF als Inhalt bleibt erhalten. Eine zusätzliche Datei-BOM wird abgelehnt. |
| `escapedMarksStayDistinctFromLiteralEscapesAndEmptyText` | Echte, maskierte und wörtliche Zeichenfolgen, Schlüssel, Wiederholungen, leere Werte und kombinierende Zeichen bleiben unterscheidbar. Bool und Zahl bleiben getrennt. |
| `listMembersRoundTripInJSONAndBothCSVDialects` | Genres, Regie und Besetzung stimmen in beiden CSV-Varianten und in JSON mit der Eingabe überein. Fehlerhafte und nicht kompakte Listen werden abgelehnt. |

## Abnahme

Der vollständige isolierte Unit-Lauf nach FIX01 ist offen. Die drei neuen Methoden und beide bisherigen Trennzeichenvarianten müssen im selben Lauf bestehen. Insgesamt sind 2.973 Methoden und 3.622 Einzelausführungen zu prüfen. Auslassungen, Wiederholungen, Neustarts, neue Warnungen und Umgebungsdiagnosen getrennt kontrollieren. Für diesen Fix sind keine UI-, Mess- oder Full-Läufe vorgesehen.

Der ursprüngliche Diagnosefehler 72 bei `simctl` trat nach den fehlgeschlagenen Assertions auf. Vorher und nachher blieb Deutsch primär, die Sprachreihenfolge unverändert. Die Beobachtung zählte keine CFPreferences-Fehler.
