# The Movie Club · Abstimmungen PR 02 · FIX01

## Befund im eingereichten Unit-Lauf

Der Swift-Quellstand entspricht der ausgelieferten Fassung von [PR 02](TMC_ABSTIMMUNGEN_PR02.md). Der Lauf vom 22.12.2026 auf dem iPhone 17 Pro mit iOS 26.5 verwendete das Scheme `filmfreaks`, Debug und den Testplan `TMC-Deutsch`. Alle 229 erwarteten Methoden in 53 Suiten sind im Ergebnis enthalten. Einschließlich Varianten stimmen alle 253 Ausführungen mit dem Testkatalog überein. Kein Fall fehlt, wurde übersprungen oder unerwartet wiederholt.

**Bestanden** haben 228 Methoden. Dazu zählen die Zeitauflösung, die Kalenderberechnung, die Tagesauswahl, gemeinsame und individuelle Startzeiten, der Schutz vor Teiländerungen, die injizierte Uhr und die Speicherung. Auch der Kalender ohne Korrekturhinweis besteht den Breitentest für alle sechs Presets.

**Fehlgeschlagen** ist `MovieNightPollCalendarHostingTests/correctionStaysWithinVariableWindowAtRegularAndMaximumTextSizes`. Xcode meldet Exit 65. Der Bericht enthält sechs Protokollstellen zur Höhenprüfung in Zeile 73 der ursprünglichen Testdatei. Sie verlangt für das Raster weniger als 31 × 44 pt. Diese Prüfung läuft mit normaler Schrift in Red Carpet und Drive-In bei 390, 540 und 768 pt. Für die schmale Liste und AX5 ist kein Fehler ausgewiesen. Die Testdatei prüft den Kalender mit dem Hinweis zur fehlenden 02:30 Uhr am 28.03.2027.

Die gekürzte Ergebnisdatei enthält weder die gemessenen Höhen noch die ausgewählte Darstellung. Eine unerwünschte Umschaltung auf die Liste und eine falsche Messung der über mehrere Spalten reichenden Hinweiszeile lassen sich damit nicht sicher unterscheiden. Die Korrektur trennt beide Messungen.

## Warnungen

- 94 verschiedene Swift-Warnstellen bei 97 Vorkommen. Keine davon liegt in einer der 29 Swift-Dateien aus PR 02. Keine Swift-Fehlerstelle und keine Laufzeitwarnung.
- Die gegenüber PR 01 zusätzliche Stelle `CachedAsyncImage.swift` in Zeile 33, Spalte 54 war bereits bei Themes PR 12 enthalten. Alle 94 Fundstellen stimmen in Pfad, Zeile, Spalte und Zeilenprüfsumme mit dieser früheren Referenz überein. Die Meldungstexte sind im Ergebnis-ZIP nicht enthalten. Die Bildkomponente bleibt unverändert.
- Ein separater Fehler 72 betrifft das Einsammeln der Simulatordiagnose. Die fehlgeschlagene Erwartung ist im Testbericht eigenständig belegt. Keine Hinweise auf einen App-Absturz, Runner-Neustart, CFPreferences-Fehler oder eine geänderte Sprachreihenfolge.

## Änderung

Die sieben Tagesspalten und ihre sechs Abstände bestimmen die benötigte Breite. Jede Woche hat eine eigene Zeile. Der Korrekturhinweis und seine Aktion folgen direkt unter der betroffenen Woche und nutzen die verfügbare Breite. Das Layout misst die natürliche Höhe mit derselben Breite, die es beim Platzieren verwendet. Die vollständige Monatsliste auf schmalen Flächen und bei Accessibility-Schriftgrößen bleibt erhalten. Auswahl, IDs, Zeitregeln, Veröffentlichung und Persistenz bleiben unverändert.

Der Hosting-Test behält sämtliche bisherigen Grenzen und Breiten. Zusätzlich prüft er 375 pt und vergleicht den Kalender mit und ohne Hinweis. Für die Korrektur mit Aktion müssen mindestens 44 pt zusätzlicher Platz vorhanden sein. Fehlermeldungen nennen im lokalen Xcode-Protokoll die Breite und die gemessene Höhe.

## Prüfung von FIX01

**Bestanden in der Arbeitsumgebung**

- Abgleich des Quellstands, der Testauswahl, der Warnstellen und des Fehlerorts mit dem eingereichten Lauf. Beide geänderten Swift-Dateien mit Tree-sitter Swift ohne Syntaxbefund geparst. Bisherige Assertions und Accessibility-Kennungen abgeglichen.
- Analytische Breitenprüfung für 320, 367, 368, 375, 390, 540 und 768 pt einschließlich der Grenze für sieben Ziele à 44 pt, sechs Abstände und die äußeren Einzüge.
- 48 von 48 Python-Tests der vorhandenen Simulatorwerkzeuge. Archiv, Prüfsummen und beide Starter auf Wegwerfkopien geprüft. Xcode- und Simulatorantworten für diese Starterprüfungen waren simuliert.

**Fehlgeschlagen in der Arbeitsumgebung**

Keine der ausgeführten Abschlussprüfungen von FIX01.

**Nicht ausgeführt für FIX01**

Swift-Typprüfung, Build und native Unit- und Hostingtests erfordern Xcode. Die iPhone- und iPad-UI-Läufe sind weiterhin vertagt. Für PR 03 zuerst den erneuten Unit- und Hostinglauf mit bestandenem Kalenderfall abwarten.

## Auf dem Mac

Das Paket auf dem bereits installierten PR 02 mit `INSTALLIEREN.command` einspielen. Anschließend aus dem FIX01-Ordner `PRUEFEN.command` starten und **1** wählen. Die Auswahl bleibt bei 229 Methoden mit 253 Ausführungen. Der Starter vergleicht Warnungen mit PR 02 und separat mit PR 01. Unter `~/TMC-Simulatortests` liegt je Lauf ein eigener Ordner mit Rohprotokoll, gegebenenfalls xcresult und `TMC-Abstimmungen-PR02-FIX01-unit-Ergebnis.zip`.

## Commit

`fix(polls): keep calendar corrections within the selected week`
