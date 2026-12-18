# Empfehlungen 11/11 · FIX02 · Diagnose und Terminbestätigung

18.12.2026 · `filmfreaks` · Debug · `TMC-Deutsch` · iPhone 17 Pro im iOS-Simulator 26.5

## Gesamtlauf auf FIX01

Der Lauf `20261218T143854Z-full-f974c078b0ea` dauerte rund 4 Stunden
und 35 Minuten. Xcode meldet für den Gesamtplan `Failed`. Der Testbaum
und die Zusammenfassung stimmen auf Methodenebene überein.

| Target | Bestanden | Fehlgeschlagen | Übersprungen | Gesamt |
| --- | ---: | ---: | ---: | ---: |
| `filmfreaksTests` | 2.645 | 0 | 0 | 2.645 |
| `filmfreaksUITests` | 254 | 2 | 13 | 269 |
| Gesamt | 2.899 | 2 | 13 | 2.914 |

Die Gerätezeile zählt Parameter einzeln. Für 232 Methoden gab es 805
Parameterausführungen. Die zusätzlichen 573 ergeben 3.472 bestandene
Ausführungen. Alle 16 Layout-Breitenfälle, die drei neuen Scrollprüfungen,
der Nutzerlauf mit derselben Film-UUID bis zur Bewertung und die vier
ausgewählten Empfehlungs-UI-Tests bestanden. Der Messtest im allgemeinen
Plan prüft nur den Aufbau. Die Messdaten stammen aus dem eigenen Lauf.

Deutsch blieb die erste Sprache. Die Reihenfolge blieb gleich, das
Buildlog enthält keine CFPreferences-Zugriffsfehler. Zwei Neustartmeldungen
des Testrunners folgten auf die Fehlschläge. Im Log ist kein App-Absturz
ausgewiesen. Erst am Ende scheiterte die getrennte Simulatordiagnose mit
Fehler 72, weil ihr Xcode-Prozess `simctl` nicht finden konnte. Die beiden
früher protokollierten Testfehler sind eigenständig.

## Was FIX02 ändert

### Einstieg in die Gruppendiagnose

`AppShellSettingsRefinementUITests/testLongContextAndMaximumTextKeepCompleteDiagnosticsReachable`
scheiterte an der Leiste „iCloud & Gruppen“ nach dem Tipp auf
`settings.sync.details`. Nach zwölf gleich langen Zügen von jeweils
38 Punkten bestätigte die alte Hilfe noch Existenz und Bedienbarkeit.
Der tatsächliche Treffpunkt ist nicht im Log enthalten. Der Test erreichte
die Prüfungen von Gruppe und Fehlertext aus PR02 FIX15 noch nicht.

Nur in dieser Variante verwendet der Einstieg jetzt `revealInViewport`
mit dem bisherigen Budget von zwölf Gesten. Jede Geste berücksichtigt
den sichtbaren Ausschnitt und die gemessene Zeile. Die nachfolgende
Gruppenzeile dient nur der Orientierung. Ein eindeutiger, aktiver und
bedienbarer Link wird einmal in der sichtbaren Mitte angetippt.
Der Test verlangt weiter die Navigationsleiste innerhalb von fünf
Sekunden, genau ein Pfadelement, den langen Gruppennamen, den Fehler
bis zur letzten Zeile und die bisherige Mindesthöhe. Falls das Ziel
ausbleibt, bleiben Abbild und Elementbaum als lokale XCTest-Anlagen
verfügbar. Der Einstieg schreibt `PR11-FIX02-Diagnose-Link` ins Log.

### Bestätigungsleiste im Filmabend

`MovieNightSchedulingUITests/testCalendarHostReleasesTheFactAndRetainsAutomaticUnanimity`
scheiterte beim Erzeugen des ersten Bestätigungstipps.
`MovieNightSchedulingFormView` hält die Aktion unter dem Formular fest.
Der bisherige Test verschob dessen Inhalt zuvor 40-mal. Zwischen dem
Warten auf Ruhe und der fehlenden Animationsmeldung vergingen 901,70 s.
Beim Erzeugen des Tipps vergingen weitere 512,98 s. Die Ursache der
Pausen lässt sich aus dem Log nicht bestimmen. Über den Erfolg der
dahinterliegenden Speicherung gibt dieser Abbruch keine Auskunft.

`confirmScheduling` verwendet jetzt `checkNightFooter` für die
angeheftete Aktion. Prüfpunkte sind Existenz, Bedienbarkeit, aktive
Schaltfläche, Fenstergrenzen, mindestens 44 Punkte Höhe und mögliche
Tastaturüberdeckung. Der Test tippt genau einmal pro Bestätigung. Er
prüft weiter das Verschwinden der Aktion innerhalb von acht Sekunden
und die Rückkehr zum Menü innerhalb von fünf Sekunden. Der Logeintrag
`PR11-FIX02 Terminbestätigung` enthält nur den Rahmen.

Auch `testExplicitEmbeddedSchedulingSurvivesAnOwnDeclineAndHomeShowsTheSameCounts`
verwendet denselben Weg für Festlegen und Freigeben. Diese zuvor
bestandene Methode ist deshalb als dritte Gegenprobe enthalten.

Die Änderungen betreffen nur die zwei UI-Testdateien und Dokumentation.
Die App, gemeinsame Testhilfen, Unit-Tests, isolierte Abhängigkeiten,
Sprache, Testplan und Messwerkzeuge bleiben unverändert.

## Eigener Messnachtrag zu FIX01

`MESSEN.command` lieferte im Modus `full` 45 gültige Proben ohne
Export- oder Umgebungsfehler. 15 getrennte Sitzungen mit je drei
aufeinanderfolgenden Cachezuständen. Xcode 27.1 (27A9275), iOS 26.5,
Fenster 402 × 874 Punkte, Version 1 für Messschema, Sammlung und lokale
Seiten. Die Swift-Prüfsumme entspricht FIX01 vor diesen UI-Teständerungen.

Median in Millisekunden bei je fünf Sitzungen je Sammlungsgröße.
Die ersten drei Spalten mit Zeiten messen bis zur Veröffentlichung in
der App. Die beiden lokalen Änderungen folgen der Rückkehr im selben
Prozess.

| Filme | Leerer Appcache | Datei nach Neustart | RAM | Bewertung | Ausblenden |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 17,40 | 14,81 | 0,27 | 15,81 | 9,40 |
| 1.000 | 38,45 | 36,09 | 0,25 | 52,13 | 20,83 |
| 5.000 | 138,15 | 137,08 | 0,25 | 223,55 | 79,50 |

Bei jeder ersten Öffnung gab es drei lokale Aufrufe. Nach Neustart gab
es je einen Dateitreffer. Alle 15 Rückkehrproben nutzten RAM ohne
erneuten Ranglauf. Für Änderung und Ausblenden zusammen gab es pro
Sitzung zwei Rangläufe, keine neuen Quellaufrufe und genau einen
nachgerückten Treffer. Bei 5.000 Filmen dauerten Profilaufbau,
Quellenvorbereitung und Sortierung der 50 Kandidaten bei leerem Appcache
im Median 58,09 ms, 47,49 ms und 2,66 ms. Zeitintervalle können sich
überlappen. Die 223,55 ms beinhalten das Speichern der Bewertung,
Veröffentlichen und Neuberechnen. Für Release und Instruments vormerken.

Die getrennte XCUITest-Beobachtung vom Tipp bis zur ersten bedienbaren
Aktion ergab je nach Größe und Cache Mediane von 2,44 bis 2,62 s mit
Testaufwand. Die Proben verwenden lokale Antworten. Aussagen zu HTTP,
Hauptthread-Blockaden oder persönlichem Nutzen erfordern eigene Prüfungen.
Das unveränderte Messpaket mit Rohdaten, Median, MAD, Minimum und Maximum
getrennt vom Funktionslauf und vom älteren Abschluss-PR5-Vergleich aufheben.

## Gezielt nachprüfen

`PRUEFEN.command` aus der FIX02-Lieferung prüft die installierten Dateien.
Der Starter nutzt den bestehenden Runner und registriert die Auswahl nur
im laufenden Prozess. Ausschließlich dedizierte iOS-Simulatoren ab iOS 26
mit DataSafety und lokalen Abhängigkeiten verwenden.

1. `iphone` auf dem iPhone-17-Pro-Simulator mit iOS 26.5. Alle drei oben
   beschriebenen Methoden müssen bestehen. Den Mac wach halten und
   währenddessen keine Eingaben im Simulator vornehmen.
2. Nach erfolgreicher Prüfung `ipad` auf einem breiten iPad-Simulator,
   möglichst iPad Pro 13 Zoll (M5) mit iOS 26.5. Das App-Fenster maximieren
   und Drehungen ermöglichen. Die 13 Methoden aus dem iPhone-Lauf benötigen
   ein breites Fenster. Sechs betreffen adaptive Navigation, eine die
   Kontextanzeige, zwei adaptive Einstellungen und vier die Clubansicht.
   Eine erneute Auslassung bleibt offen.
3. Je Lauf beim angezeigten Ergebnisordner das eigene `TMC-UI-Ergebnis.zip`
   aufheben. Erwartet sind vollständige Auswahl, keine Fehler oder
   Auslassungen, unveränderte Sprachreihenfolge und null
   CFPreferences-Zugriffsfehler. Bei einem Fehler zuerst nur das Paket
   des betroffenen Laufs zurückgeben. Die vier bereits bestandenen
   Methoden im Modus `empfehlungen` sind für diese Korrektur optional.

Erfolgreiche Nachläufe belegen die betroffenen Methoden separat.
Ein späterer gemeinsamer grüner Lauf wäre als eigener Nachweis zu führen.
Die [manuellen Prüfungen und der Clubvergleich](TMC_EMPFEHLUNGEN_PR11.md)
bleiben offen.
