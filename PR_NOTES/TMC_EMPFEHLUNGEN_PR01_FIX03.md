# TMC-EMPFEHLUNGEN-PR01-FIX03

## Auswertung des eingesandten Vergleichslaufs

Auf dem iPhone-17-Pro-Simulator mit iOS 26.5 bestand der Jahresschalter
mit echtem Prozessneustart erneut. Vor und nach dem Neustart waren
jeweils vier Gesten nötig. Im Kalender gelang die erste Suche im
Raster nach fünf Gesten. Die Agenda erschien bei größter Schrift.

| Messung im Querformat bei größter Schrift | FIX01 | FIX02 |
|---|---:|---:|
| Unterkante der Navigation | 110 pt | 110 pt |
| Unterkante des Kontextkopfs | 248 pt | 248 pt |
| Höhe der Bereichswahl | 72,67 pt | 36 pt |
| Unterkante der Bereichswahl | 324,67 pt | 96 pt |
| Oberkante der Tableiste | 338 pt | 338 pt |
| Aus den Rahmen abgeleitete freie Höhe | 13,33 pt | 90 pt |

Auf dem Stand FIX02 war die Bereichswahl erreichbar und 45,33 pt
breit. Trotz der Mindestgröße am SwiftUI-Label meldete XCTest eine
Höhe von 36 pt. Der Test brach in
`MovieNightAdaptiveUITests.swift` in Zeile 163 bei der Forderung
nach mindestens 44 pt Höhe ab. Die danach folgenden Prüfungen
blieben offen. Die 90 pt lassen sich aus den protokollierten
Rahmen berechnen. Sie sind kein Messwert für FIX03.

Die Diagnose meldet anschließend einen Testrunner-Neustart und
Fehler 72 beim Sammeln der Simulatordiagnose. Xcode fand dabei
`simctl` nicht. Es gibt keinen expliziten App-Absturz im Protokoll.
Die Sprachabfragen vor und nach dem Lauf ergaben jeweils Deutsch,
die Reihenfolge blieb unverändert. Es gab keine protokollierten
Zugriffsfehler auf Einstellungsdateien.

## Umsetzung

In der Shell steht das Rastermenü bei kompakter Höhe und
Bedienungshilfenschrift neben dem Gruppen- und Profilbereich. Sein
Label reserviert 52 × 52 pt einschließlich der rechteckigen
Bedienfläche. Die Seitentaste hat eine eigene Kennung und weiterhin
den zugänglichen Namen „Bereich wechseln“ sowie den aktuellen
Bereich als Wert. Das Menü enthält Kalender, Roulette und Abstimmungen.
Alle drei Einträge nutzen das bestehende Binding mit unveränderter
Kontextprüfung und Entwurfsübergabe.

Die reduzierte Breite für die Namen ist der verbleibende Zielkonflikt.
Beim vorherigen Lauf war der Kopf 734 pt breit. Menü und Rand
beanspruchen nun zusammen 60 pt. Zusätzliche Umbrüche können die
Höhe verändern. Die Schrift und die natürliche Höhe der Kontextzeile
bleiben erhalten. Die realen Rahmen werden im neuen Lauf erneut
gemessen. Die 44-pt-Prüfungen, die Zeitgrenzen und die Anzahl
zulässiger Gesten bleiben bestehen.

## Testzuordnung

| Typ oder Fall | Prüfung |
|---|---|
| `AppShellContextInset`, `AppShellContextRow`, `AppShellView.clubDestination` | Gemeinsamer Kopf mit unverändertem Standardweg. Vorhandene Kontext- und Layouttests sowie die zusätzliche Prüfung auf genau einen Kopf im Kalender. |
| `MovieNightPlanningView`, `MovieNightPlanningSectionPlacement` | Alle fünf Bedienungshilfengrößen, normale Schrift, Höhenklassen und fehlender Shell-Kontext in `MovieNightPlanningSectionMenuTests`. |
| `MovieNightPlanningContextMenu`, `MovieNightPlanningSectionMenu` | Fläche des echten Menülabels für alle drei Bereiche und Rechenprobe für die beiden gemeldeten Fehler. |
| `MovieNightPlanningContextRowTests` | Messung der gemeinsamen Zeile mit echtem `ContentContextBar`, Testnamen, größter Schrift, beiden Schreibrichtungen und Aktivitätszähler. Zusätzlich schmale Breite, lange Namen, ausgeblendete Aktivität und fehlende Shell-Aktion. Lokale Bildabhängigkeit, transiente Einstellungen, feste Locale. |
| `MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges` | Beide Messwerte vor der ersten Größenprüfung, Reichweite von Gruppe, Profil, Aktivität, Erinnerung und Vorschlag, Terminöffnung mit passender Notiz und gleichbleibender Store-Kennung. |
| `DisplaySettingsRelaunchUITests/testHiddenMovieYearSurvivesRelaunchWithStalePreferences` | Unveränderter Gegencheck des bereits bestandenen Jahresschalters. |

## Native Abnahme

Mit `Tools/TMCSimulator/TEST.command` weiterhin `fix01` wählen. Das
ist der Name der Vergleichsauswahl. Bei Erfolg auf demselben isolierten
Simulator `quick`, `unit` und `ui` ausführen. Für beide vollständigen
Targets dient `full`. Debug und Release für den Simulator auf neue
Meldungen prüfen. Die automatisierten App-Tests setzen die
DataSafety-Isolation mit lokalen Ressourcen voraus.

Bei größter Schrift im Querformat zusätzlich den Bereich wechseln,
zurück zum Kalender navigieren und die Lesbarkeit mit langen Namen
prüfen. Die normale Bereichsleiste bei regulärer Höhe und die
eigenständige Präsentation mit „Fertig“ prüfen. Im Fehlerfall das
aktuelle Ergebnis-ZIP aufheben. Im Log stehen die Rahmen unter
`TMC-FIX01` und die gemeinsame Messung unter `TMC-FIX03`.
