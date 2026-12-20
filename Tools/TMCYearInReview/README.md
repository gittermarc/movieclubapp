# Rückblick PR09 · Jahresauswertung separat messen

Der Starter misst die Jahresauswertung im isolierten Debug-Build. Die 60 Proben je früherem Stand, Scrollmessungen und die 45 Entdecken-Proben behalten ihren ursprünglichen Versionsbezug. Die Zahlen dieser Messung sind damit nicht direkt vergleichbar.

## Auf dem Mac

Im Ordner mit `filmfreaks.xcodeproj` ausführen. Erforderlich sind Python ab 3.9 unter `/usr/bin/python3`, Xcode und ein iOS-Simulator ab iOS 26. Für die Messung eignet sich beispielsweise ein iPhone 17 Pro im Hochformat auf iOS 26.5. Für Vergleiche dasselbe Ziel, dieselbe Fenstergröße und eine ähnliche Last des Macs verwenden. Andere Läufe beenden. Den Simulator während der Messung nicht bedienen oder drehen.

```bash
Tools/TMCYearInReview/MESSEN.command --check
Tools/TMCYearInReview/MESSEN.command --list
caffeinate -di Tools/TMCYearInReview/MESSEN.command --mode quick
```

Der Starter fragt nach der Nummer aus der Simulatorliste. Ein Doppelklick startet ebenfalls die kurze Probe. Für die spätere Messreihe dieselbe Simulator-ID wählen. Alternativ akzeptiert `--destination` die vollständige UUID eines Ziels aus der Liste.

Erst nach einem erfolgreichen Kurzlauf die große Messung ausdrücklich wählen.

```bash
caffeinate -di Tools/TMCYearInReview/MESSEN.command --mode full
```

| Modus | Umfang |
| --- | --- |
| quick | Eine frische Sitzung mit 100 Filmen, Funktionsprobe ohne belastbare Streuung |
| full | Fünf Durchgänge mit je 100, 1.000 und 5.000 Filmen, insgesamt 15 eigenständige Sitzungen |

Ein Aufruf startet genau eine Methode `filmfreaksUITests/YearReviewPerformanceUITests/testYearReviewMeasurement`. Die UI-Testvorlage liegt außerhalb der Testtargets. Nur die temporäre Kopie erhält diese Swift-Datei und einen seriellen UI-Messplan mit erhaltenen Anhängen. Die regulären Modi von `Tools/TMCSimulator` starten diese Messung nie. Der Starter prüft das Projekt, das Scheme, den Plan, die Datenquellen v1 und die wiederverwendeten Werkzeugmodule. Die temporäre Kopie wird nur bei unveränderter Eigentumsmarke und Ordneridentität entfernt.

Die Zielwahl nutzt ausschließlich die vorhandenen Simulatorwerkzeuge. Vor dem Start erfolgt eine zweite Prüfung des gewählten Ziels. Das Werkzeug liest die Sprachreihenfolge vor und nach dem Aufruf ohne jede Änderung. Ist der Anfangsstand unbekannt, bleibt die App geschlossen. Der Starter wiederholt keine Messung. Die App akzeptiert nur ein passendes DataSafety-Profil und bestätigt Sitzung, Lauf und Simulator. Jede Sitzung verwendet getrennte Prozesse zur Vorbereitung, Messung und gezielten Bereinigung eigener Ressourcen. Live-Dienste und native Freigabe bleiben gesperrt.

## Synthetischer Bestand und Prüferwartung

`PerformanceCollection` einschließlich Generator und Manifest bleibt in Version 1. Die sechs Profile und die festen Filmdaten gelten für den 18. Oktober 2030, 12 Uhr UTC, gregorianisch, de_DE.

| Filme insgesamt | Gesehen | Datiert | 2030 | Ganzes Jahr 2029 | Filme mit Beitrag je Messprofil in 2030 | Nach Korrektur 2030 / 2029 / zweites Profil 2030 |
| ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 100 | 80 | 64 | 64 | 0 | 32 | 63 / 1 / 31 |
| 1.000 | 800 | 640 | 233 | 292 | 116 | 232 / 293 / 115 |
| 5.000 | 4.000 | 3.200 | 233 | 292 | 116 | 232 / 293 / 115 |

Die Ausgangsliste enthält ein, drei bzw. zwölf belegte Jahre. Bei 100 Filmen weist der Rückblick den anfänglich unzulässigen Wechsel zu 2029 ab. Die vier Zeitwerte für Hin- und Rückwechsel entfallen vollständig. Ein späteres zusätzlich belegtes Jahr durch die Korrektur ändert diese Stichprobe nicht. Für die beiden größeren Bestände liefert der Vergleich bis 18. Oktober 2029 vor der Korrektur 233 Filme. Das volle Jahr 2029 hat 292. Die positiven synthetischen Genre-IDs gehören nicht zum Katalog. Es werden daher null Filme mit zugeordnetem Genre erwartet.

Der letzte Schritt korrigiert die Sichtung des zweiten Films vom 17. Oktober 2030 auf den 17. Oktober 2029 über den lokalen Datumseditor. Sein einzelner Textbeitrag wechselt mit ihm das Jahr. Die Zahlenbasis bleibt unverändert. Die anschließende Kontrolle liest die Speicherung innerhalb der isolierten Sitzung erneut.

Vor dem ersten Öffnen müssen die Arbeitszähler leer sein. Wiederholte Auswahl desselben Jahres und derselben Perspektive lösen keine erneute Berechnung aus. Insgesamt entstehen zwei Indizes, zwei bzw. vier Clubberechnungen, drei persönliche Berechnungen und ein Renderaufruf. Erwartet sind null zusätzliche Quellenabrufe einschließlich Refresh. Das Lesen bereits veröffentlichter Werte und der gezielte Persistenznachweis sind keine solchen Abrufe.

## Welche Zeit gehört wohin?

Alle Werte sind verstrichene Millisekunden. Die App benutzt eine monotone Uhr. Die Messintervalle können sich überschneiden. Zeitwerte nicht addieren und keine feste Mindestgeschwindigkeit aus einem Simulatorlauf ableiten.

| Feld | Messgrenze im App-Prozess |
| --- | --- |
| prepareMS | Isolierte Vorbereitung des Bestands mit Manifest und Defaults-Prüfung |
| startupMS | Ab Initialisierung der Messsitzung bis zum geprüften, noch ungeöffneten Storestand im neuen Prozess |
| indexMS | Erster Aufbau des produktiven Jahresindexes, einschließlich des Übergangs zur Hintergrundarbeit |
| clubMS | Öffnung bis zur gültigen Clubveröffentlichung einschließlich erstem Index |
| previousMS, returnMS | Auswahl bis zur Veröffentlichung für 2029 bzw. zurück zu 2030, nur bei zwei oder mehr Ausgangsjahren |
| personalMS | Erste persönliche Auswertung |
| memberMS | Anderes Profil auswählen, auf Club zurückfallen und persönliche Auswertung neu öffnen |
| cardMS | Karte aus dem persönlichen Ergebnis öffnen, PNG erzeugen, dekodieren und Freigabezuordnung prüfen |
| correctionMS | Lokale Datumskorrektur bis zur neuen Veröffentlichung, vor dem separaten Neuladen zur Belegprüfung |

Die mit `ui` beginnenden Zeitwerte misst XCUITest separat. Sie beginnen vor Prozessstart oder Tipp auf die jeweilige Messsteuerung. Sie schließen das Warten auf die Rückmeldung und bei den fachlichen Schritten die Prüfung des sichtbaren Ergebnisses in der produktiven Ansicht ein. `uiCorrectionMS` umfasst auch die Speicherkontrolle. Die Messsteuerung ruft unmittelbar die produktiven Aktionen auf. Navigation durch das Club-Dashboard gehört zum getrennten Funktionstest. Für den internen Index gibt es keinen separaten UI-Tipp. Die Zeiten sind weder CPU- noch Release- oder Netzwerkmessungen. Der Betriebssystemcache ist unkontrolliert.

## Ergebnis und Grenzen

Jeder Aufruf erhält einen eigenen Ordner unter `~/TMC-Rueckblickmessungen`. Je Modus nur die jeweilige **PR09-Messwerte.zip** zur Auswertung weitergeben. Diese fünf Dateien werden aus den zugelassenen Feldern im Speicher erstellt.

- `status.json` enthält die getrennten Befunde für Testbaum, Sprachen, CFPreferences, Abbrüche, Export und Stichproben.
- `environment.json` enthält Gerätefamilie, Betriebssystem, Architektur, Xcode, Messversion und SHA-256 der drei Swift-Quellbäume sowie der hinzugefügten Vorlage.
- `samples.jsonl` enthält die Rohwerte, Isolationsbestätigung und einen pro Lauf abgeleiteten Sitzungsprüfwert. Keine Simulator- oder Sitzungs-UUID wird veröffentlicht.
- `summary.csv` enthält für jedes gemessene Feld je Größe n, Median, MAD, Minimum und Maximum. MAD ist der Median der absoluten Abweichungen vom Median.
- `SUMMARY.md` zeigt Messzeiten und Arbeitszähler. Bei 100 Filmen steht für die nicht gemessenen Jahreswechsel „entfällt“.

Ein gültiger Lauf verlangt `valid=true`, `matrix=complete`, `testPassed=true`, `diagnosticsPassed=true`, vollständigen Export und 1/1 bzw. 15/15 eindeutige Sitzungen. Neben der Zusammenfassung prüft der Starter den vollständigen Testbaum und die Übereinstimmung der Ziel- und Laufkennungen. Falsche Daten, fremde Felder, doppelte Proben, ungeklärte Sprachänderungen, CFPreferences-Fehler, Laufzeitwarnungen, Diagnosefehler 72, Abstürze und Runnerneustarts sperren die Abnahme. Unvollständige Läufe dienen nur der Diagnose. Bei ungültigem Datenformat werden die Proben zurückgehalten.

Bei Problemen das Ergebnis-ZIP aufheben. Fehlt es, zuerst den Modus und die bereinigte Fehlermeldung im Terminal übermitteln. `Measurement.xcresult`, `Attachments`, `tests.json`, `summary.json`, `observation.json`, `xcodebuild.log` und `xcresulttool.log` zur lokalen Fehlersuche behalten. Sie können Screenshots, Pfade und Gerätekennungen enthalten. Weder diese Daten noch ein Abbild der Projektkopie gehören in den anonymisierten Bericht.

## Ohne Apple-SDK

```bash
Tools/TMCYearInReview/MESSEN.command --check
Tools/TMCYearInReview/MESSEN.command --mode full --check
python3 -B -m unittest discover -s Tools/TMCYearInReview/tests -v
```

Die Vorprüfung erzeugt und kontrolliert nur die temporäre Kopie und den Messplan. Die Werkzeugtests verwenden synthetische Daten und simulierte Apple-Werkzeugantworten. Es werden keine App-Messungen ausgeführt.
