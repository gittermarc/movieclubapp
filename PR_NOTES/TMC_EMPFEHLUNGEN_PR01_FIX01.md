# TMC-EMPFEHLUNGEN-PR01-FIX01

## Befund am 14.12.2026

Die eingesandten Läufe stammen vom Stand mit PR01. Der iPhone-17-Pro-
Simulator lief mit iOS 26.5. Die beiden Fehler betreffen bestehende
Bedienwege. Der Empfehlungsrechner ist an keinem der beiden beteiligt.

| Lauf | Beleg | Was damit offenblieb |
|---|---|---|
| `quick` | 25/26. Nach zwölf gleichartigen Gesten fand XCTest die Kennung `appearance.showMovieYearInLists` unter den Schaltern nicht. Die unabhängige Prüfung der Prozessmarke bestand. | Die Prüfung scheiterte vor dem Umschalten. Über den gespeicherten Jahreswert nach Neustart sagt der Fehler nichts aus. |
| `ui` | 13/14. Im ersten Raster waren 23 kurze Gesten nötig. Beim Wechsel zur größten Schrift erschien die Agenda. Die Bereichswahl erreichte mindestens 44 pt. Die Differenz von Unter- und Obergrenze betrug danach −20,67 pt. | Der folgende Tipp auf das Ereignis blieb ungeprüft. Wie viel Höhe auf Testpanel, Kopf, Navigation und Menü entfiel, ist aus dem alten Protokoll nicht einzeln ablesbar. |
| `unit` | Die Zusammenfassung meldet 2.363 bestandene und keine fehlgeschlagenen oder übersprungenen Tests. | Die vollständige Einzelliste war nicht Teil der Zusammenfassung. Die neue Layoutprüfung ist erst in FIX01 enthalten. |

Bei Quick und UI protokollierte Xcode nach den Assertions einen Neustart
des Testrunners und Fehler 72 bei der Diagnosesammlung. Der
Diagnoseprozess fand `simctl` nicht. Daraus allein lässt sich kein
Absturz der App ableiten. Die vorliegenden Sprachvergleiche blieben
jeweils bei Deutsch, ohne protokollierten Zugriff auf unlesbare
Einstellungsdateien.

## Was sich ändert

### Erscheinungsjahr

`AppearanceSettingsView` kennzeichnet die Liste und den benachbarten
Datumsschalter. Der Test sucht innerhalb dieser Liste anhand der
bisherigen Jahreskennung oder der exakten deutschen Beschriftung.
Bei einer umschließenden Zelle muss der eigentliche Schalter eindeutig
sein. Der Datumsschalter hilft nur bei der Scrollrichtung. Er ist nie
das Tippziel. Die Testmethode kontrolliert weiterhin den Anfangswert 1,
das Umschalten auf 0, den Prozessneustart mit veralteter Präferenz in
derselben lokalen Sitzung und den wiederhergestellten Wert 0.

### Kalender

`MovieNightPlanningSectionBar` reduziert nur bei kompakter Höhe und
Bedienungshilfenschrift den vertikalen Rand auf 2 pt je Seite. Das gilt
für die gemeinsame Bereichswahl in Kalender, Roulette und Abstimmungen.
Schrift, Auswahl, Kontextkopf, Tabbar und tatsächlicher Öffnungsweg
bleiben erhalten.

Für den isolierten Kalenderfall ersetzt `AppShellUITestCalendarPanel`
die mehrzeilige Testleiste durch eine 32 pt hohe Zeile oberhalb der
Shell. Dieser Wert betrifft allein die Teststeuerung. Die App behält
ihre 44-pt-Anforderung. `AppShellUITestPlanningData`,
`AppShellUITestStage` und `AppShellUITestFixtureRoot` verwenden den
bestehenden lokalen Koordinator und den festen Zeitpunkt aus
`AppShellUITestClubData.now` für Ereignisse und Starttag. Die Leiste
signalisiert Bereitschaft erst nach der Vorbereitung der Planungsdaten.
Andere Testfälle und die Performance-Matrix verwenden ihre bisherigen
Aufbauten.

### Gesten und Diagnose

`AppShellUITestCase+Viewport` verwendet `ShellViewportGesture` für
beide Wege. Die Schritte bleiben innerhalb der aktuellen sichtbaren
Fläche und wechseln bei ausbleibendem Fortschritt die horizontale
Position. Richtungswechsel verkürzen den Weg. Die Obergrenzen von
12 bzw. 40 Gesten bleiben bestehen. Die Zeitgrenzen der bisherigen
Prüfungen bleiben erhalten. Die Verfahren ändern keine weiteren
Scrollhelfer.

`AppShellUITestCase+Evidence` protokolliert Rahmen unter `TMC-FIX01`.
Beim Schriftwechsel steht auch die vorzeichenbehaftete freie Höhe im
Protokoll. Screenshots und Elementhierarchien an den Messpunkten werden
bei Erfolg verworfen. Bei Fehlern sind sie im lokalen `Tests.xcresult`
zu suchen. Der Ergebnisexport nimmt sie nicht automatisch auf.

`Tools/TMCSimulator/run.py` prüft die exakte Zweierauswahl.
`toolchain.py` bestätigt die Werkzeuge unter demselben Xcode und setzt
`DEVELOPER_DIR` und `PATH` nur für den Lauf. Ob die Xcode-interne
Diagnosesammlung die Umgebung übernimmt, bleibt auf dem Mac zu prüfen.
`ui_report.py` weist einen erneuten Diagnosefehler getrennt vom
Testergebnis aus. Es gibt keine automatische Wiederholung.

## Testzuordnung

| Test | Prüfung |
|---|---|
| `DisplaySettingsRelaunchUITests/testHiddenMovieYearSurvivesRelaunchWithStalePreferences` | Erreichbarer Jahresschalter vor und nach echtem Neustart, unveränderte Wertefolge. |
| `MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges` | Raster, 320-pt-Agenda, zurück zum Raster, größte Schrift, freie Höhe über 44 pt und Öffnen des ersten Filmabends mit derselben Store-Kennung. |
| `MovieNightPlanningLayoutTests` | Bestehende Prüfungen und neuer Vergleich der Menü- und Leistenhöhe bei 320 und 760 pt Breite, regulärer und kompakter Höhe für alle Bereiche mit größter Schrift. |
| `ShellViewportGestureTests` | Drei Geometriefälle im UI-Testtarget. Synthetische Überlappung, Grenzwerte 44/45 pt, versetztes Fenster, fehlende oder leere Ziele, Richtungswechsel und Stillstand. |
| `Tools/TMCSimulator/tests/test_fix01.py` | Auswahl, Zielprüfung, Ergebnisexport, falsche oder übersprungene Fälle, Werkzeugpfade und separate Diagnosemeldung mit lokalen Testdoubles. |

## Noch auf dem Mac zu prüfen

Im Projektordner `Tools/TMCSimulator/TEST.command` starten. Je Durchgang
denselben isolierten iOS-Simulator wählen. Zuerst `fix01`, danach
`quick`, `unit` und `ui`. Für beide vollständigen Targets samt
Geometrieprüfungen `full` ausführen. Debug und Release für den Simulator
auf neue Warnungen prüfen. DataSafety, Testplan, lokale Ressourcen,
Sperre produktiver Dienste und globale Sprache bleiben unangetastet.

Je Lauf `observation.json` kontrollieren. Erwartet werden
`languageOrderChanged == false` und `preferencesErrorLines == 0`.
Ein fehlender Sprachvergleich bleibt offen. Bei Fehlern Modus,
Simulator- und Xcode-Version sowie die erste Meldung mit Datei und Zeile
festhalten. Für `fix01` und `ui` das jeweilige `TMC-UI-Ergebnis.zip`
zurückgeben. Sonst Log, Beobachtung und vorhandene Ergebnis-JSONs
beilegen. Bei fehlenden Rahmen die passenden lokalen Anhänge aus dem
betroffenen isolierten Fall prüfen und gezielt exportieren.
