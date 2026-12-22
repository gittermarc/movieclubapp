# Filmjahr · PR 08 FIX01 · Kartenformate und Monatsbreite

## Natives Ergebnis vor dem Fix

In TMC-Filmjahr-PR08-unit-Ergebnis.zip meldet Xcode auf dem iPhone 17 Pro mit iOS 26.5 für filmfreaksTests im Plan TMC-Deutsch 624 bestandene und eine fehlgeschlagene Methode. Alle 153 Suiten, 625 Methoden und 728 Ausführungen stimmen mit der Auswahl überein. Kein Fall fehlt, wurde übersprungen oder zusätzlich wiederholt. Der Lauf endete mit Code 65.

In YearInReviewCardGeometryTests.fixedSizesOwnTheirLimitsAndTextInsets betreffen die Meldungen in Zeile 16 und 17 die beiden direkten Vergleiche mit Divisionen für 4:5 und 9:16. Das gefilterte Ergebnis liefert keine ausgewerteten Operanden. Die genaue Ursache innerhalb der Testausdrücke ist damit offen. Die Prüfungen der PNG-Matrix, der falschen Zielgröße und der Vorschau bestanden. Die implementierten Abmessungen von 1080 × 1350 und 1080 × 1920 ergeben rechnerisch die geforderten Seitenverhältnisse.

Alle 64 Swift-Warnungen waren in den 71 Meldungen aus PR07 enthalten. Keine stammt aus einer in PR08 gelieferten Swift-Datei. Sieben vorherige Meldungen fehlen in diesem Lauf. Das belegt keine dauerhafte Behebung. Der Bericht weist keine Swift-Kompilierfehler, Laufzeitwarnungen, Abstürze, Ereignisschleifen oder Neustarts aus. Der einzelne Diagnosemarker 72 ist getrennt von den beiden Testmeldungen erfasst. Deutsch blieb erste Sprache, die Sprachreihenfolge blieb erhalten.

## Änderungen

- Der Geometrietest verwendet explizit als CGFloat typisierte Sollwerte und vergleicht vor dem Testmakro exakt. Bei Abweichung nennt er Format, Ist- und Sollwert. Zusätzlich prüft er Breite mal 5 gegen Höhe mal 4 und Breite mal 16 gegen Höhe mal 9. Alle bisherigen Grenzwerte und Prüfungen bleiben bestehen. Die App zeichnet, prüft und übergibt die Karten unverändert.
- Der Monatsname hatte eine aus der Zeichenzahl geschätzte Größe und eine horizontal unbeschränkte Idealbreite. Jetzt stehen kompletter Name und farbiger Punkt in einer einzigen Textzeile mit 92 Prozent der verfügbaren Motivbreite. Nur die Schrift dieser Zeile kann bei Platzmangel schrumpfen. Die Ausgangsgröße für Mai und Juni bleibt erhalten. Der Filmstreifen und die Bedienung beziehen ihre Breite aus derselben Spalte. Die Auswahl der Filme, die Datumsregeln, die tatsächlichen Bildzugriffe und die Navigation bleiben unberührt.
- Die Messung des Monatsnamens ergänzt die bestehende Geometrieprobe im Debug-Simulator. Der Text bleibt innerhalb der kombinierten Ansage. Für jede Breite wird pro Test ein einziges isoliertes Fenster mit einem Controller verwendet.

## Nachprüfung auf dem Mac

| Menü | Geplante Auswahl mit PRUEFEN.command |
| --- | --- |
| 4 · Kurzprüfung auf dem iPhone | YearInReviewCardGeometryTests und YearInReviewCalendarWidthTests, 4 Methoden mit 8 Ausführungen |
| 1 · Unit auf dem iPhone | 154 Suiten, 626 Methoden mit 733 Ausführungen einschließlich der Kurzprüfung |
| 2 · UI auf dem iPhone | 13 Suiten, 64 Methoden und 54 lokale Aufnahmen |
| 3 · UI auf dem iPad | Gleiche vollständige Rückblickauswahl wie auf dem iPhone |

Die neue Suite verwendet ein synthetisches Jahr mit einem Film und einem eigenen Beitrag pro Monat. Der echte Monatswechsel im Modell liefert die zu messenden Szenen für „Unser Jahr“ und „Mein Jahr“. Bei 280, 320, 402, 430 und 768 Punkten, Standardschrift und AX5 werden 240 Layouts ohne produktive Bildquelle geprüft. Verglichen werden die Außenkanten von Szene, Monatsauswahl und Navigation mit Mai. Textmitte, Titelbreite, Datumszeile und Fenstergrenzen werden gesondert geprüft. Die 5.632 bisherigen Layoutprüfungen bleiben erhalten.

Der UI-Fall testShortAndLongMonthsKeepTheSameCalendarEdges öffnet die lokale Historie 2025 offline und prüft bei 320 Punkten Mai, September, Dezember, Februar und erneut Mai. Die Aufnahmen PR08-FIX01-Mai und PR08-FIX01-September stehen nach dem jeweiligen UI-Lauf im lokalen Ordner Bilder. Die übrigen [Prüfungen aus PR08](TMC_FILMJAHR_PR08.md) einschließlich der tatsächlichen Übergabe bleiben offen, soweit sie der Unit-Lauf nicht erfasst.

## Stand der Auslieferung

Die statische Prüfung umfasst die Syntax der geänderten Swift-Dateien, die Testauswahl, die lokale Schriftdatei und den Vergleich mit dem ursprünglichen PR08-Paket. Die vier vorhandenen Python-Werkzeugsuiten bestanden hier 98 Tests. Der Installer wird in einer Kopie geprüft. Die Prüfung der vier Startmodi verwendet simulierte Xcode-Antworten.

Für FIX01 stehen die native Kompilierung, die tatsächlichen Testläufe und die Sichtkontrolle aus. Vor Ort in beiden Perspektiven kurze und lange Monate einschließlich Oktober wählen. Links und rechts auf gleiche Ränder, vollständigen Namen mit Punkt, lesbare Filmdaten und erreichbare Monatsauswahl achten. Die Ansicht zusätzlich bei großer Schrift und im geteilten iPad-Fenster prüfen. Die Bilder im Prüfordner bleiben lokal.
