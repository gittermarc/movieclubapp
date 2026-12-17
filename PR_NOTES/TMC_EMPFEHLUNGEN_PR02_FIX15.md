# Empfehlungen PR 02 · FIX15 · 17.12.2026

## Befund auf FIX14

Im Lauf `20261217T084435Z-full-a4a54fbf499f` scheiterten zwei der 254
UI-Methoden am abschließenden `isHittable` in
`AppShellUITestCase+Scrolling.swift`, Zeile 61. Die Elemente existierten.
Mit der bisherigen festen Zuglänge pendelte die Suche zuletzt bei
jedem Versuch zwischen den Richtungen. Exakte Zielrahmen dieser beiden
Suchen sind im alten Log nicht enthalten.

| Test im Modus `fix15` | Beobachtung | Weiterhin zu bestätigen |
|---|---|---|
| `AppShellSettingsRefinementUITests/testLongContextAndMaximumTextKeepCompleteDiagnosticsReachable` | Der Detail-Link öffnete sich. Beim Fehlertext wechselte die Richtung achtmal in zwölf Zügen. | Im realen Detail den langen Gruppennamen und den vollständigen Fehler bis zur letzten Zeile des Mitgliederfehlers erreichen. Die Textfläche muss höher als 70 Punkte sein. |
| `MovieNightAdaptiveUITests/testNarrowAccessibilityAgendaSelectsAnEmptyDayWithoutChangingContext` | Der erste Termin war vorhanden. In 40 Zügen wechselte die Richtung 32-mal. Die Tageswahl wurde noch nicht erreicht. | Zwei verschiedene Termine in der schmalen Agenda prüfen, zum Datum zurückkehren, einen leeren Tag wählen und dieselbe Store-Identität behalten. |

## Umsetzung und Grenzen

`AppShellUITestCase+Viewport.swift` verwendet weiter die bestehende
`ShellViewportGesture`. Die Anfangsrichtung ist für ein noch nicht
messbares Ziel wählbar. Bei einem bekannten Rahmen entscheidet dessen
Position. Die bereits verwendeten Aufrufe für Jahresanzeige und
Kalender im Querformat behalten ihre Voreinstellung.

Für Gruppe und Fehler stehen je zwölf Gesten zur Verfügung. Die
jeweilige Folgezeile dient ausschließlich der Orientierung beim
Nachladen einer Listenzeile. Der Einstieg über Einstellungen und
„iCloud & Gruppen“ bleibt unverändert. Das Erreichen der beiden
Texte verlangt weiterhin Existenz und tatsächliche Bedienbarkeit.

Die Agenda verwendet die vorhandenen Argumente `-planning-large-text`
und `-shell-ui-calendar-viewport`. Die zweite Option aktiviert das
kompakte Testpanel und den festen Ausgangszeitpunkt 18.10.2030,
12 Uhr UTC. Die App wählt den Tag aus derselben Testuhr wie die beiden
Termine. Der erste Monatstag ist damit leer. Der Test verwendet
die reale Tagesauswahl und prüft nach dem Wechsel zusätzlich, dass
keine Terminzeile übrig ist. Der Kalenderrahmen ist auf 320 Punkte
begrenzt, mit einem Punkt Messtoleranz. Für den Hin- und Rückweg
gelten je 40 Gesten. Die App-Schrift bleibt auf der größten Stufe.

Der externe Starter enthält weiterhin alle älteren Auswahlen.
`fix15` umfasst ausschließlich die beiden fehlgeschlagenen Methoden.
Die Diagnose im Buildlog kennzeichnet die drei Ziele mit
`FIX15-Diagnose-Gruppe`, `FIX15-Diagnose-Fehler` und
`FIX15-Agenda-Termin` sowie die Rückkehr mit `FIX15-Agenda-Datum`.
Bildschirmfotos und Elementbaum bleiben beim bestehenden lokalen
XCTest-Anhang. Die beiden Ergebnisse im Simulator und ein erfolgreicher
Gesamtlauf stehen aus. Keine Änderungen an produktiven Quellen,
DEBUG-Fixtures, Unit-Tests, Simulatorwerkzeugen im Projekt oder Testplan.
