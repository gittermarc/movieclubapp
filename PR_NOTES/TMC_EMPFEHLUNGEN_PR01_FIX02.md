# TMC-EMPFEHLUNGEN-PR01-FIX02

## Rückmeldung zum Stand FIX01

Der Lauf auf dem iPhone-17-Pro-Simulator mit iOS 26.5 hat beide
ausgewählten UI-Methoden ausgeführt. Der Jahresschalter war vor und nach
dem Neustart jeweils nach vier Gesten erreichbar. Der Test bestand
einschließlich der Prüfung mit veralteter Präferenz.

Im Kalender erreichte der Test zunächst den richtigen Eintrag nach fünf
Gesten. Der Wechsel zwischen Raster, schmaler Agenda und Raster gelang.
Beim Wechsel zur größten Schrift erschien die Agenda. Vor der nächsten
Geste scheiterte die Prüfung in `MovieNightAdaptiveUITests.swift` auf
dem damaligen Stand in Zeile 166.

| Gemessene Kante im Fenster mit 874 × 402 pt | Raster | Größte Schrift |
|---|---:|---:|
| Testpanel unten | 32 | 32 |
| Navigation unten | 110 | 110 |
| Gruppenkopf unten | 160 | 248 |
| Bereichswahl unten | 201 | 324,67 |
| Tableiste oben | 338 | 338 |
| Verbleibende Höhe | 137 | 13,33 |

Der Kontextkopf wächst von 48 auf 136 pt. Das zugängliche Menü darunter
beansprucht weitere 72,67 pt zuzüglich Abstand. Die erste Korrektur der
Abstände und der Testleiste reichte damit nicht aus. Beim vorigen
UI-Lauf hatte die Differenz −20,67 pt betragen.

Die Diagnose meldet einen Testrunner-Neustart nach der Assertion und
anschließend Fehler 72 beim Aufruf von `simctl` durch Xcode. Im Log
gibt es keine explizite Absturzmeldung der App. Der Starter konnte den
Simulator vor und nach dem Lauf auslesen. Die Sprache blieb Deutsch,
`languageOrderChanged` war `false` und `preferencesErrorLines` war 0.
Ein separater Fehler der Xcode-Diagnosesammlung bleibt offen.

## Änderung in der App

Bei kompakter Höhe und Bedienungshilfenschrift verlegt
`MovieNightPlanningView` die Bereichswahl in der App-Shell als
Rastersymbol in die vorhandene Navigationsleiste. Die Menüpunkte
Kalender, Roulette und Abstimmungen behalten das bisherige Binding
einschließlich der Kontext- und Handoff-Prüfungen. Anzeige des aktiven
Bereichs, VoiceOver-Name „Bereich wechseln“ und ausgewählter Menüpunkt
bleiben erhalten. Die Erinnerung und der Filmabendvorschlag behalten
ihre eigenen Aktionen.

Die normale Bereichsleiste bleibt im Hochformat mit regulärer Höhe,
bei normaler Schrift und im separaten Planungsblatt erhalten. Die
zweizeilige Kontextanzeige und die maximale Schriftgröße bleiben
unverändert. Die Auswahl verändert weder die Kalenderdaten noch
die Store-, Tab- oder Fensteridentitäten.

Bei unveränderten übrigen Rahmen liegen zwischen Kontextende und
Tableiste 338 − 248 = 90 pt. Der native Simulator muss die tatsächlichen
Rahmen und die Bedienbarkeit nachweisen. Der Test misst auch die
Unterkanten von Navigation und Kontext. Das verhindert einen zu hohen
Wert, wenn die Bereichswahl in die Navigationsleiste wandert.

## Testzuordnung

| Bereich | Nachweis |
|---|---|
| `MovieNightPlanningSectionPlacement` | `MovieNightPlanningSectionMenuTests` prüft alle fünf Bedienungshilfengrößen, normale Schrift, kompakte, reguläre und unbekannte Höhen sowie fehlenden Kontext. |
| `MovieNightPlanningSectionMenu` und `MovieNightPlanningSectionPicker` | Größenprüfung des Symbols für alle drei Bereiche und bisherige Layoutprüfungen der eingebetteten Leiste. Die Messung im Hosting-Controller deckt die native Toolbar-Belegung allein nicht ab. |
| `MovieNightPlanningView` und `MovieNightPlanningSheetView` | Der UI-Fall prüft die tatsächliche Bereichswahl, die Nachbaraktionen in der Navigation, die freie Höhe und das Öffnen des Termins. Das separate Blatt verwendet weiterhin den oberen Inset. |
| `MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges` | Die strikte Grenze bleibt bei mehr als 44 pt, die Mindestgröße des Menüs bei 44 × 44 pt. Alle drei Testtermine verwenden denselben Film. Die zusätzliche Notiz „Lokaler Filmabend 1 mit vollständiger Beschriftung“ belegt den tatsächlich geöffneten Termin. |
| `DisplaySettingsRelaunchUITests/testHiddenMovieYearSurvivesRelaunchWithStalePreferences` | Unveränderter Gegencheck des bereits bestandenen Neustartwegs. |

## Auf dem Mac noch offen

Im Projektordner `Tools/TMCSimulator/TEST.command` starten und weiterhin
`fix01` auswählen. Bei erfolgreichem Zweierlauf `quick`, `unit` und
`ui` anschließen. Für die vollständigen Targets zusätzlich `full`
verwenden. Nur isolierte iOS-Simulatoren mit DataSafety und lokalen
Abhängigkeiten einsetzen. Die Werkzeuge, die Prüfauswahl, die Zeitgrenzen
und der Messnachtrag zu Abschluss-PR 5 bleiben unverändert.

Den Menüwechsel und die Erreichbarkeit von Erinnerung und Vorschlag
auch bei Drehung mit größter Schrift im isolierten Simulator prüfen.
Im separaten Blatt den erhaltenen Bereichswechsel und „Fertig“ prüfen.
Die native Abnahme ist noch offen.

Im Fehlerfall das `TMC-UI-Ergebnis.zip` des jeweiligen Laufs aufheben.
Die unveränderten Rahmenprotokolle tragen `TMC-FIX01`, die neue
Höhenberechnung trägt `TMC-FIX02`. Falls der Log die Ursache offenlässt,
die relevanten Anhänge aus `Tests.xcresult` für Kalender-Maximalschrift,
Kalender-Agenda oder Kalender-Detail gezielt exportieren.
