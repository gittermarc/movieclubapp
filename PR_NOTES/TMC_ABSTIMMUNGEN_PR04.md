# TMC-Abstimmungen · PR 04/13 · Termine mit einem Tipp beantworten

Stand 22.12.2026 · App, Target und Scheme `filmfreaks` · iOS 26 · Swift 5

## Ausgangspunkt und Umfang

Die Swift-Quellen des gelieferten Projekts stimmen mit dem bestandenen PR03-Unit-Lauf überein. Dessen 323 Methoden in 83 Suiten mit 372 Ausführungen liefen auf einem iPhone 17 Pro mit iOS 26.5. Die bisherigen Kalender-, Zeit-, Einladungs- und Veröffentlichungswege sind enthalten. Die [Gestaltungsvorlage](TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf) liegt bytegleich außerhalb der Targets. Seiten 2 und 7 betreffen diese Änderung.

- Das Detail zeigt „Wann kannst du?“ und erklärt die separate Zusage. Eine Karte pro Termin vereint die eigene Wahl und den aufklappbaren gespeicherten Stand. Wochentag, Kalenderdatum, Zeit, eventueller UTC-Versatz und abweichende Gerätezeit kommen aus der bisherigen Planungszone. Die Reihenfolge folgt der UTC-Minute. Die Options-ID bleibt stabil.
- „Passt“, „Vielleicht“ und „Passt nicht“ ändern den Entwurf direkt. „Zurücksetzen“ öffnet nur diesen Termin. Die Auswahl ist mit Haken und VoiceOver-Wert erkennbar. Haptik ist an eine tatsächliche Änderung gebunden. Bei wenig Breite oder großer Schrift stehen die Tasten untereinander.
- „Alle offenen Termine passen“ ergänzt ab zwei offenen künftigen Optionen die fehlenden Antworten. Rückgängig wirkt unmittelbar auf diese Ergänzung. Eine Einzeländerung, ein eigener Konflikt, Speichern, Verwerfen oder ein ungültiges Profil verhindern ein späteres Überschreiben. Der Fortschritt lässt vergangene Termine aus. Sie bleiben erkennbar und einzeln nach den bisherigen Regeln bearbeitbar.
- „Antworten speichern“ erlaubt Teilantworten und die leere Rücknahme eines gespeicherten Satzes. Annahme, laufende Speicherung, fehlende Bestätigung, Lesemodus und Konflikt bleiben unterscheidbar. Ein neuer eigener Gerätestand muss über `reviewLatest` geprüft werden. Der Entwurf bleibt dabei erhalten. Bei einem Speicherfehler bleibt der originale Auftrag mit allen IDs für die Wiederholung bestehen.
- Die Zähler, Namen und Tabelle stammen aus derselben Auswertung der gespeicherten Stimmen. Gleiche Namen werden über die Mitglieds-UUID unterschieden, auch wenn ein Name bereits einen Nummernzusatz trägt. Widersprüche, unlesbare Stimmen und frühere Mitglieder bleiben kenntlich. Die breite iPad-Tabelle ersetzt vorübergehend die Karten. Die Auswertung zur Festlegung behält ihre Rangfolge.
- Die bestehende Fenstersitzung schützt Eingaben bei Tabwechsel, Wegwischen und Wechsel zu Information oder Festlegung. Bei Layoutänderungen orientiert sich die Ansicht an der zuletzt bearbeiteten sichtbaren Antwort oder am sichtbaren Termin nahe der Mitte. Die isolierte Hosting-Prüfung der Einladung wartet vor der Eingabe auf `viewDidAppear`.

Es gibt keine Änderung am Projektformat, am CloudKit-Schema, an der Persistenz oder an der Zustellung. Die Datumswahl ist keine Teilnahmezusage. Eine separate Benachrichtigung, automatische Speicherung, neue Festlegungsbedienung und spätere Filmwahländerungen sind ausgeschlossen. [Poll-Vertrag](../Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) · [Architektur](../ARCHITECTURE_NOTES.md) · [Abnahme](../SERIES_ACCEPTANCE.md)

## Konkrete Auswahl für Xcode

`PRUEFEN.command` verwendet das gemeinsame Scheme `filmfreaks`, Debug und `TMC-Deutsch.xctestplan`. Wahl 1 ist zuerst vorgesehen. Der Starter prüft die Auswahl anhand der Swift-Quellen und des xcresult einschließlich der Varianten. Die vollständige Methodenliste liegt im Lieferordner in `Pruefung/Auswahl.json`.

| Wahl | Ziel | Erwartet |
|---|---|---|
| 1 · unit | Unit und Hosting | 338 Methoden in 84 Suiten, 387 Ausführungen einschließlich Varianten |
| 2 · ui-iphone | vorhandener iPhone-Simulator ab iOS 26 | 18 Methoden, zurückgestellt |
| 3 · ui-ipad | vorhandener iPad-Simulator ab iOS 26 | 18 Methoden, zurückgestellt |

Die Unit-Auswahl enthält alle Methoden aus PR 03 und 15 zusätzliche. Die unmittelbar betroffenen Suiten sind vollständig enthalten.

| Suite | Methoden | Schwerpunkte |
|---|---:|---|
| `MovieNightPollBallotSurfaceTests` | 13 | Teilantwort, Rücknahme, Sammelwahl, Rückgängig, neue Stimmen, Rechte, Wechsel A → B → A, Wiederholung, Annahme und Sync |
| `MovieNightPollComparisonSurfaceTests` | 11 | Reihenfolge, Zeitwechsel, Namen, Gleichstand, geschützte Inhalte und Positionsausgleich |
| `MovieNightPollCloseProtectionTests` | 10 | Wegwischen, Tabwechsel, Abbruch, Schließen und mehrere Fenster |
| `MovieNightPollBallotRuleTests` | 5 | vollständiger eigener Satz, vergangene Optionen, Ersetzen und Rücknahme |
| `MovieNightPollEvaluationTests` | 5 | Zähler, verwendete Revisionen, ignorierte Stimmen, unveränderte Ergebniskodierung |
| `MovieNightPollAnswerHostingTests` | 2 | alle sechs Presets, 288 pt Inhalt bei 320 pt Fensterbreite, Red Carpet und Drive-In zusätzlich mit 508 und 720 pt, AX5, Kontrast, reduzierte Transparenz und Bewegung, Tabelle |
| `MovieNightPollInvitationHostingTests` | 2 | Einladung, aktives Eingabefeld und vollständiges Erscheinen des Fensters |

Die 18 UI-Methoden je Gerätefamilie verteilen sich auf `MovieNightPollTimeUITests` (11), `MovieNightAdaptiveUITests` (3), `MovieNightRecommendationsUITests` (2), `AcceptancePlanningUITests` (1) und `MovieNightThemeUITests` (1). Die drei neuen Methoden verwenden den echten Editor und die bestehenden isolierten Simulatorgruppen.

1. `testPartialAnswerAndResetAreSavedOnlyOnRequestAndSurviveOfflineRestart` prüft Entwurf, gespeicherte Zähler, zwei ausdrückliche Speicherungen, zwei Neustarts, die leere Rücknahme und das echte lokale Journal.
2. `testPreviousVotesAndNewDraftSurviveCancelledTabChange` prüft eine ältere Frage mit UTC, einen vergangenen Termin, gespeicherte Namen und den abgebrochenen bzw. bestätigten Wechsel.
3. `testOpenDatesUndoAndWideComparisonKeepEachDraftThroughResize` prüft Einzeltasten, Sammelwahl, Rückgängig, Presetwechsel und 320 pt mit AX5. Auf dem iPad wechselt der Test zusätzlich zur breiten Tabelle und zurück.

## Bestanden in der Arbeitsumgebung

- Eingabe, alle geänderten Originale, PDF und Xcode-Auswahl wurden gegen die Quellen geprüft. Der SHA-256-Wert des Swift-Bestands vor dem Einbau ist `d314a3686e13f8dff4011a4442b5f1024c6904be2f178f382c368ed6144257db`.
- Alle 48 Python-Tests unter `Tools/TMCSimulator/tests` bestanden. Die Testdaten enthalten bewusst Fehler- und Diagnosefälle.
- Alle 33 neuen oder geänderten Swift-Dateien wurden mit Tree-sitter syntaktisch untersucht. Keine Parserbefunde. Der statische Abgleich umfasste auch 19 Bedienkennungen und Präfixe.
- Eine unabhängige Python-Referenzprüfung bestätigte die beiden Berliner 02:30-Uhrzeiten am 31.10.2027 mit New Yorker Vortag sowie 28.672 Kombinationen von Antwortzuständen und Zeitgrenzen, darunter 5.381 rücknehmbare Sammelwahlen. Damit wurde kein Swift-Code ausgeführt.
- Auf Wegwerfkopien liefen 14 Installer-Prüfungen einschließlich Konflikten, Sicherung, Wiederholung und automatischer Rücknahme bei einem provozierten Fehler. 33 weitere Prüfungen betrafen die Teststarter und die Auswertung mit simulierten Werkzeugantworten für alle drei Modi, falsches Ziel, fehlende, übersprungene und wiederholte Fälle, Warnungen und unvollständige Ergebnisse.
- Die ZIP-Prüfung umfasst 43 vollständige Projektdateien, Manifest und Vorher-/Nachher-Prüfsummen, beide ausführbaren Starter, Python- und Shell-Syntax, Pfade, neue Links und Ausschluss von Buildprodukten und Secrets.

## Fehlgeschlagen

Kein offener Fehler in den oben tatsächlich ausgeführten Prüfungen. Erwartete Abbrüche bei manipulierten Kopien und simulierten Fehlerberichten gehören zu den bestandenen Negativtests.

## Nicht ausgeführt und offene Geräteprüfungen

Linux ohne Swift-Compiler, Xcode oder iOS-Simulator. Swift-Typprüfung, Debug- und Release-Build, native Unit- und Hosting-Tests sowie beide UI-Läufe stehen aus. Damit ist auch die Warnungsbilanz für PR 04 offen. Der Starter vergleicht mit 60 bekannten Swift-Warnstellen aus PR 03 und zusätzlich 94 aus PR 02. Beim Einzelhinweis zu einem unausgeglichenen UIKit-Übergang aus PR 03 war die Ursache offen. `UIKitContext` erfasst bei erneutem Auftreten die benachbarten Testmarker. Die Änderung am Fokusfenster ist eine Vorsichtsmaßnahme.

Auf schmalem iPhone und iPad mit variabler Fensterbreite alle Presets, 44-pt-Ziele, Haken, vollständige Texte, VoiceOver-Reihenfolge und Werte, AX5, Kontrast, reduzierte Transparenz und Bewegung sowie Haptik prüfen. Beim Wechsel Red Carpet ↔ Drive-In und bei neuen Fremdstimmen muss die sichtbare Karte erhalten bleiben. Auf zwei Geräten eigene Konflikte und fremde Stimmen, Rechteentzug, Offline-Annahme und spätere Bestätigung prüfen. Die echten UI-Läufe sind wie vereinbart zurückgestellt.

## Installation und Ergebnis

Lieferordner vollständig entpacken, `INSTALLIEREN.command` öffnen und bei Bedarf den Ordner mit `filmfreaks.xcodeproj` auswählen. `PRUEFEN.command` bietet drei getrennte serielle Läufe ohne Änderung der Systemsprache. Unter `~/TMC-Simulatortests` bleiben Rohlog und gegebenenfalls xcresult lokal. Das jeweilige `TMC-Abstimmungen-PR04-<Lauf>-Ergebnis.zip` enthält `Ergebnis.json`.

`feat(polls): answer dates inline and separate drafts from saved counts`
