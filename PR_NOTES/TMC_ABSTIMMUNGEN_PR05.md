# Abstimmungen 05/13 · Termine vergleichen und genau einen Abend festlegen

Stand 22.12.2026 · Projekt, App, Scheme und Target `filmfreaks` · iOS 26 · Swift 5

## Ausgangsstand

Die 2.861 Swift-Dateien des eingereichten Projekts entsprechen dem bestandenen PR04-Unit-Lauf. Der SHA-256-Wert des Quelleninventars lautet `02251943669f6a85dddf53405b70300c537be57e259b5f798cc9a22483b13c1d`. Im eingereichten PR04-Lauf auf dem iPhone 17 Pro unter iOS 26.5 bestanden 338 Methoden in 84 Suiten mit 387 Ausführungen. Die früheren UI-Läufe blieben zurückgestellt.

Die [Gestaltung](TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf) liegt unverändert außerhalb der Targets. Relevant sind die Vergleichskarten auf Seite 2, Rückmeldungen und Abgrenzung auf Seite 6 sowie Gestaltung und Zugänglichkeit auf Seite 7.

## Bedienung und Garantien

- Im Antwortdetail sieht das berechtigte erstellende Mitglied „Termin festlegen“. „Weiter bearbeiten“ behält die Eingabe. „Änderungen verwerfen“ gilt nur für den gezeigten Entwurf. „Speichern und weiter“ wartet auf den belegten eigenen Stand. Bei Fehler, offener Speicherwiederholung, weiterem Entwurf oder ungeklärtem Konflikt bleibt der Editor sichtbar. Ein lokaler Beleg kann mit ausstehendem Sync in den Vergleich führen. Eine fehlende verbindliche Schreibmöglichkeit bleibt gesperrt.
- Der einmalige Übergang liest Berechtigung und Vergleich neu. Der sichtbare Editor schützt das ursprüngliche Fenster. Der zweite Editor wird erst nach geklärtem Übergang eingeblendet. Aktivierung, Profil und Rechte müssen auch nach einem Wechsel von A über B zurück nach A noch zur ursprünglichen Sitzung passen.
- „Welcher Abend passt?“ zeigt genau eine direkt wählbare Karte je Termin in Rangfolge. Gespeicherte Stimmen lassen sich nach Namen aufklappen. „Passt“ geht vor „Vielleicht“. Bei Gleichstand ordnen Zeit und ID die Anzeige. „Passt am besten“ gilt nur für einen alleinigen ersten Platz. Ein frischer Vergleich hat keine Vorauswahl. Auch ein schlechter platzierter künftiger Termin kann gewählt werden. Vergangene Termine bleiben gesperrt.
- „Termin prüfen“ zeigt den konkreten Zeitpunkt einschließlich gespeicherter Planungszone, Zeitversatz bei Mehrdeutigkeit und gegebenenfalls Gerätezeit, dazu Notiz und Folgen. „Abbrechen“ schreibt nichts. Nur „Diesen Termin festlegen“ übergibt die angezeigte Operations-ID. Der festgelegte Abend verwendet `resultEventID` und übernimmt den Titel sowie gegebenenfalls die durch eine Leerzeile getrennte Notiz. Film und Teilnahme aller Personen bleiben offen.
- Ein anderer Stimmenstand, eine geänderte Frage, Mitgliedschaft, fehlende Berechtigung oder abgelaufene Startzeit stoppt die offene Wahl. Die Prüfung umfasst die Einzelstimmen der aktuellen Mitglieder, auch bei gleichen Summen. Der bestehende Gruppenabruf liefert bei Erfolg einen neu zu prüfenden Stand. Bei entzogener Berechtigung muss das Detail nach Klärung neu geöffnet werden.
- Ein bereits gebundener Auftrag behält seine IDs und Auswertung, auch bei späterer Stimme oder inzwischen vergangener Startzeit. Nach einem Fehler oder Neustart lässt sich derselbe Auftrag prüfen und fortsetzen. Nur eine nachweislich noch nicht verbindlich angenommene Auswahl darf aufgegeben werden. Ein nicht geklärter Serverstand bleibt geschützt.

Es gelten die [Regeln für den Terminvergleich](../Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05). Die Prüfung erfasst die gelesenen lokalen und entfernten Stände. Bei noch ungelesenen entfernten Stimmen gibt es keine gruppenweite atomare Garantie. Die bestehende bedingte Festlegung am Poll bleibt maßgeblich. Keine neue Persistenz, CloudKit-Felder, Nutzdatenmigration, Refresh-Schleife oder Testschalter. Keine Änderung der Filmwahl, Kalenderkopien, Erinnerungen, Projektdatei oder Testpläne. Die gemeinsame Kinokarte folgt in PR 10.

## Konkrete Testauswahl

Die verbindliche Liste aller Methoden, Varianten und Quelldateien steht im Lieferpaket in `Pruefung/Auswahl.json`. Der Starter prüft das aktuelle Quellinventar vor dem Lauf und gleicht die Methoden und Ausführungen anschließend mit `xcresult` ab. Der Umfang aus PR 04 bleibt erhalten.

| Wahl | Ziel | Erwartet |
|---|---|---|
| 1 | Unit und Hosting | 359 Methoden in 86 Suiten, 408 Ausführungen einschließlich Varianten |
| 2 | iPhone-UI | 24 Methoden in 5 Suiten |
| 3 | iPad-UI | dieselben 24 Methoden in 5 Suiten |

| Neue Unit- und Hosting-Fälle | Anzahl | Schwerpunkt |
|---|---:|---|
| `MovieNightPollDecisionRequestTests` | 7 | Alle drei Entwurfswege, abgewiesene Übergabe, wartender Speicherbeleg, lokaler Sync, Lesefehler mit identischer Wiederholung, eigene Gegenstimme und Gruppenwechsel |
| `MovieNightPollDecisionHostingTests` | 2 | Rang, Gleichstand, Auswahlwert, Namensliste, Bestätigung, wiederholte Stunde und Tageswechsel, alle sechs Presets, AX5, 288 pt sowie 508 und 720 pt bei Red Carpet und Drive-In |
| `MovieNightPollFinalizationSurfaceTests` | 7 | Abbruch, alte Bestätigungs-ID, neue Stimmen und Einladung, Mitglieder und Rechte, Uhrgrenze während der Zulassung, Doppeltipp und Wechsel |
| `MovieNightPollFinalizationPlanTests` | 1 | Gleicher Rang und bewusste letzte Wahl |
| `MovieNightPollFinalizationWinnerRecoveryTests` | 2 | Vertauschte Einzelstimmen und Wiederaufnahme nach Beginn |
| `MovieNightPollFinalizationRetirementTests` | 1 | Geänderter lokaler Stand vor Bindung und erlaubte Aufgabe |
| `MovieNightPollResultHandoffTests` | 1 | Fensterschutz, echte reservierte Identität, Notiz, kein Film und getrennte Teilnahme |

`MovieNightPollTimeHostingTests` verwendet die neue Vergleichsansicht. Der bisherige UI-Weg von der bewussten Terminwahl über den Neustart bis zum Öffnen des Ergebnisses bleibt erhalten. Vier zusätzliche Fälle in `AcceptancePlanningUITests` decken Weiterbearbeiten und Verwerfen, Speichern mit neuem Gleichstand, abgelaufene Termine sowie Rang zwei mit Doppeltipp ab. Zwei zusätzliche Fälle in `MovieNightPollTimeUITests` prüfen die lokale Annahme mit gesperrtem Festlegen und die letzte Karte beim Wechsel zwischen Red Carpet und Drive-In mit 320 pt, AX5, aufgeklappten Namen und Vorschau.

## Prüfergebnisse zu PR 05

### Bestanden

- Abgleich des Eingangs mit dem PR04-Ergebnis, des Lieferumfangs mit dem Originalarchiv und der unveränderten PDF. Alle 34 neuen oder geänderten Swift-Dateien wurden mit Tree-sitter syntaktisch geprüft. Testinventar, vorhandene Testmethoden, Kennungen und Aufrufstellen wurden statisch abgeglichen.
- Unabhängige Referenzrechnung für 262.144 Antwortkombinationen bei drei Terminen und drei Mitgliedern, darunter 49.408 geteilte erste Plätze. Prüfung beider Berliner 02:30-Uhrzeiten vom 31.10.2027 und des Vortags in New York. Diese Rechnungen führen keinen Swift-Code aus.
- `python3 -B -m unittest discover -s Tools/TMCSimulator/tests` im Projektordner mit allen 48 bestandenen Tests der vorhandenen Simulatorwerkzeuge.
- Starter auf Wegwerfkopien mit 14 Installer-Prüfungen und 33 weiteren Prüfungen der Befehle und simulierten Ergebnisse. Geprüft wurden unter anderem Wiederholung, Originalkonflikt, Pfadschutz, Sicherung und Rücknahme bei Fehler, alle drei Menüpunkte, geänderte Quellen und Testpläne, fehlende, übersprungene und wiederholte Fälle, falsche Ziele, Warnungen und unvollständige Ergebnisdaten. Xcode, Simulatoren und Ergebniswerkzeuge wurden dafür nachgebildet.
- Archivstruktur, Prüfsummen, beide ausführbaren Starter und vollständige Projektdateien geprüft. Keine privaten Konfigurationsdateien, Rohlogs oder Buildprodukte im Paket.

### Fehlgeschlagen

Beim ersten Probelauf ordnete die Erwartung des externen Prüfszenarios alle 94 früheren Warnstellen unveränderten Dateien zu. Eine betraf jedoch den mitgelieferten Handoff-Test. Dieser hält die veränderliche Freigabe jetzt in einem Objekt am MainActor. Das Prüfszenario kontrolliert auch, dass eine simulierte Meldung an dieser inzwischen geänderten Zeile erneut auffällt. Nach der Korrektur blieben keine Fehlschläge der ausgeführten Prüfungen offen.

### Nicht ausgeführt

Unter Linux stehen Xcode, Apple-SDKs und iOS-Simulatoren nicht zur Verfügung. Swift-Typprüfung, App-Build, die 408 nativen Unit- und Hosting-Ausführungen und beide UI-Läufe für PR 05 sind offen. Keine Aussage zu neuen nativen Warnungen vor dem ersten echten Lauf. Die zurückgestellten UI-Läufe und die manuelle Abnahme bleiben getrennt.

## Installation und Abnahme am Mac

1. Lieferordner außerhalb der Targets entpacken und vollständig belassen. `INSTALLIEREN.command` starten und bei Bedarf den Ordner mit `filmfreaks.xcodeproj` auswählen. Eine Sicherung mit Rücknahmeliste entsteht neben dem Projekt. Zur reinen Vorprüfung ist `./INSTALLIEREN.command --check` möglich.
2. `PRUEFEN.command` mit Wahl 1 starten. iOS-Simulator ab iOS 26 auswählen. Die Starter benötigen Python ab 3.9. Der Testlauf nutzt `filmfreaks`, `TMC-Deutsch.xctestplan` und serielle Ausführung. Die Systemsprache bleibt unverändert. Später Wahl 2 und 3 separat mit vorhandenen deutschsprachigen Simulatoren durchführen.
3. Unter `~/TMC-Simulatortests` liegen pro Lauf das Rohlog, gegebenenfalls `Tests.xcresult` und `TMC-Abstimmungen-PR05-<Lauf>-Ergebnis.zip` mit `Ergebnis.json`. Erfolg, fehlende und übersprungene Methoden, Varianten, Warnungen und Laufzeithinweise getrennt beurteilen. Die Referenzen enthalten die 94 bekannten Swift-Warnstellen aus PR 04 und 60 aus PR 03. Der Vergleich nach Datei, Zeileninhalt und Spalte kann anderslautende Meldungen an derselben Stelle zusammenfassen.
4. Manuell auf schmalem iPhone und iPad bei wechselnder Fensterbreite prüfen. Stimme und Auswahl mit VoiceOver, 44-pt-Zielen, AX5, hohem Kontrast sowie reduzierter Bewegung und Transparenz verfolgen. Bei Themewechsel auf Haken, Fokus, Position und Entwurf achten. Auf zwei Geräten späte Gegenstimme, Schreibrechtsentzug, Offline-Übergang, Wiederanlauf und die einzige reservierte Event-ID in privater und geteilter Gruppe prüfen. Live-CloudKit und echte Haptik sind offen.

## Commit

`feat(polls): choose a date in the comparison and safely finalize one movie night`
