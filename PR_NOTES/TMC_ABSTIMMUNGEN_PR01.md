# Abstimmungen · PR 01/13 · Deutsche Planungszeit

22.12.2026 · [Gestaltung, Seiten 1, 2 und 7](TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf) · [Zeitregeln](../Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01)

**Quellstand umgesetzt. Die native Abnahme steht aus.** Das Paket setzt auf dem beigefügten Projekt auf. Die Gestaltungsvorlage ist bytegleich als `TMC-Abstimmungen.pdf` abgelegt. Die Quellgruppen von App, Unit- und UI-Tests bleiben synchronisiert. Die PDF und die beiden Mac-Starter liegen außerhalb der Targets.

## Was sich für den Club ändert

- Das Formular startet mit zwei leeren Zeilen. Alle neuen Termine gelten in deutscher Ortszeit. Ein unverändertes Formular lässt sich ohne Rückfrage schließen. Die bisherigen Textfelder für Datum und Uhrzeit bleiben bis PR 02 aktiv.
- Am 28.03.2027 gibt es in Berlin keine 02:30 Uhr. Die Eingabe bleibt stehen und verlangt eine andere Uhrzeit. Am 31.10.2027 gibt es zwei Möglichkeiten. Der Text nennt den Abstand, die beiden Tasten nennen den Zeitpunkt vor bzw. nach der Umstellung und den UTC-Versatz. Eine Wahl zeigt einen Haken. Jede Änderung von Datum, Uhrzeit oder Planungszone löscht die betreffende Wahl. Ein Wechsel des Designs oder das Bearbeiten der Notiz erhält sie.
- Alle Terminangaben basieren auf dem gespeicherten Zeitpunkt und der ursprünglichen Planungszone. Bei abweichender Ortszeit folgt „Bei dir“ mit eigenem Datum. Die gesprochene Beschriftung verwendet den ausgeschriebenen Wochentag. Auch eine wiederholte Stunde am Aufenthaltsort erhält ihren Versatz.

| Planung in Berlin | UTC-Minute | Anzeige in New York am Vorabend |
|---|---:|---|
| So., 31.10.2027 · 02:30 Uhr (UTC+02:00) | 30 415 710 | Sa., 30.10.2027 · 20:30 Uhr |
| So., 31.10.2027 · 02:30 Uhr (UTC+01:00) | 30 415 770 | Sa., 30.10.2027 · 21:30 Uhr |

## Umsetzung und Grenzen

1. **Eingabe.** `MovieNightPollLocalTime` definiert den gemeinsamen Standard und löst Komponenten mit gregorianischem Rückvergleich, `.strict`, `.first` und `.last` auf. Ein zweiter Versatz muss denselben Ortszeitwert tatsächlich ergeben. Die Dauer der Umstellung ist variabel. `MovieNightPollOptionDraft` trennt das Einlesen der Texte von dieser Prüfung. Der Entwurf merkt sich zulässige Zeitpunkte oder den Fehler je unveränderter Eingabe. Die aktuelle Uhrzeit wird nie zwischengespeichert.
2. **Annahme.** Der Entwurf prüft die Textgrenzen, die Identitäten und zwei bis zwölf verschiedene künftige UTC-Minuten mit `MovieNightDatePollContent.validatePublication`. Der eigentliche Command prüft die Regeln erneut. Der bestehende Store verwendet beim Vorprüfen den ursprünglichen Auftrag. Nach Zugangsprüfung und vorausgehendem Schreibvorgang liest er die injizierte Formularuhr direkt vor `commitPoll` erneut. Im synchronen Speicherabschnitt hat ein bereits geschriebener identischer Beleg Vorrang. Ohne Beleg sperrt ein inzwischen abgelaufener Termin die Anlage. Das Formular bleibt korrigierbar. Bei unbestätigter Speicherung bleibt der Auftrag samt IDs für „Speicherung prüfen“ erhalten.
3. **Anzeige.** `MovieNightPollTimes` erstellt die Beschriftung einmal pro Option und Ansicht für die eigene Antwort, den gespeicherten Konfliktstand, die Karten und die Matrix. Die Festlegung nutzt dieselbe Projektion. Bestätigung, ausgewählter Termin und gespeicherter Stimmenstand stammen aus der ursprünglichen Abstimmung in `plan.baseline`. Ein bekannter Zeitpunkt ohne belegbare Ausgangszone kann nur als „Gerätezeit“ ausgewiesen werden. Ein ungültiger Poll bleibt gesperrt. Die Anzeige repariert keine Nutzlast.
4. **Bedienung.** Die Formularzeilen nutzen die bisherigen Flächen und Felder. Für die Doppelstunde kommen die eingelassene Fläche und die Auswahltasten der Planung hinzu. Die Kennung `movieNight.poll.create.time-zone` entfällt. Die Zeilen verwenden unter `movieNight.poll.option.<Nummer>` die Ausgänge `issue`, `preview`, `occurrence.first` und `occurrence.last`. Die Ergebniszeit ist über `movieNight.poll.result.time` erreichbar.
5. **Unverändert.** Originalgruppe, Aktivierung, Mitgliedschaft, Berechtigung, Schutz pro Fenster, lokaler Annahmebeleg, ausstehende Synchronisierung, Ergebnis-ID und Übergabe bleiben beim bisherigen Besitzer. Der Ergebnisabend erhält weiterhin den exakten gewählten Zeitpunkt. Keine Migration, neuen CloudKit-Felder, geänderten Kalenderkopien oder Erinnerungen. Der Kalender zur Mehrfachwahl, neue Antwortbedienung, Filmwahl und Übersicht gehören zu späteren Schritten.

## Prüfstand der Lieferung

| Status | Prüfung | Ergebnis |
|---|---|---|
| Bestanden | Swift-Syntax | Alle 26 geänderten oder neuen Swift-Dateien mit dem Swift-Parser von tree-sitter geprüft. Keine Syntaxfehler oder fehlenden Knoten. Der Parser prüft keine Typen oder Swift-Makroexpansionen. |
| Bestanden | Zeitwerte als unabhängige Referenz | Python `zoneinfo` bestätigt die oben genannten UTC-Minuten, die Berliner Lücke, Tageswechsel, Schaltjahr, UTC 1970 und die UI-Daten 2030/31. Die Versatzrechnung wurde für jede Minute von 2027 in Berlin, New York und auf Lord Howe mit dem zweiten Vorkommen der lokalen Zeit verglichen. Alle 1 576 800 Vergleiche stimmten überein. |
| Bestanden | Bestehende Simulatorwerkzeuge | 48 Python-Tests aus `Tools/TMCSimulator/tests` bestanden. |
| Bestanden | Installer | 12 Prüfungen auf entpackten Wegwerfkopien, darunter Vorprüfung, lokale Änderungen, belegte Neupfade, Symlinks, beschädigter Paketinhalt, abweichendes Scheme, Sicherung, erzwungener Schreibfehler mit bytegenauer Rücknahme und Wiederholung. |
| Bestanden | Prüfstarter | 30 Prüfungen mit simulierten Werkzeugantworten für Gerätewahl, Quellabgleich, alle drei Modi, fehlende, übersprungene und wiederholte Methoden, falsche Varianten, falsches Ziel, Warnungen, Sprachbefund, Diagnose 72, fehlendes Ergebnis und Fehlerpfade. Fehlerfälle müssen als solche erkannt werden. |
| Bestanden | Lieferumfang | Manifest und Projektstruktur, ausführbare Starter, unveränderte PDF, Testplan, Scheme und Ausschluss von Zugangsdaten, Nutzerzustand und Buildprodukten geprüft. |
| Fehlgeschlagen | Lokale Prüfungen | Keine offenen Fehlschläge der ausgeführten Prüfungen. |
| Nicht ausgeführt | Native Builds und Tests | Linux-Umgebung ohne Swift-Compiler, Xcode, Apple-SDK und Simulatoren. Debug, Release, Typprüfung, Swift Testing, Hosting, XCTest, neue native Warnungen und die gesamte Regression sind offen. |
| Nicht ausgeführt | Geräte und Cloud | Manuelle Darstellung, VoiceOver und Zwei-Geräte-Abnahme mit realen Berechtigungen und CloudKit stehen aus. |

## Auswahl auf dem Mac

Nach der Installation im entpackten Lieferordner `PRUEFEN.command` öffnen. Das Scheme `filmfreaks` und der Testplan `TMC-Deutsch.xctestplan` laufen seriell in Debug auf einem vorhandenen iOS-Simulator ab Version 26. Die Systemsprache bleibt unverändert. Die vollständige Liste in `Pruefung/Auswahl.json` im Lieferordner wird vor dem Start mit den Quellen und hinterher mit dem Ergebnisbaum verglichen.

### 1 · Unit und Hosting

**212 Methoden in 48 Suiten, mit Varianten 231 Ausführungen.** Der Umfang enthält alle Suiten mit Präfix `MovieNightPoll` sowie `AcceptancePollClockTests`, `AcceptancePlanningJourneyTests`, `MovieNightFilmPollDateSurfaceIsolationTests`, `MovieNightThemeTests` und `MovieNightThemeHostingTests`.

| Schwerpunkt | Methoden | Wesentliche Prüfungen |
|---|---:|---|
| MovieNightPollFormDraftTests | 8 | Komponenten und Texte, ungültige Tage, Schaltjahr, Lücke, Doppelstunde, neue Wahl, Grenzen und Identitäten |
| MovieNightPollFormModelTests | 10 | Leerer Entwurf, UTC, Ablauf während der Zugangsprüfung, Korrektur, identische Wiederholung nach Lesefehler, A → B → A und ausstehende Synchronisierung |
| MovieNightPollComparisonSurfaceTests | 8 | Berlin, New York und gleicher Versatz in Wien, Tageswechsel, gespeicherte Fremdzone, halbstündige Umstellung, unbekannte Herkunft, beschädigter Poll und vorhandene Stimmregeln |
| AcceptancePollClockTests | 4 | UTC 1970, Ablauf vor Speichern und Festlegung, beide Berliner Vorkommen 2027 mit Neustart |
| MovieNightPollTimeHostingTests | 3 | 36 Konfigurationen der Eingabezeilen und 12 für Vergleich und Ergebnis. 288, 508 und 720 pt Inhaltsbreite, normale Schrift und AX5, sechs Presets mit Schwerpunkt Red Carpet und Drive-In, Kontrast und reduzierte Effekte |
| Weitere 43 Suiten | 179 | Fachregeln, Vergleich, Antworten, lokale Annahme, Transport, Wiederaufnahme, Ergebnis, Navigation, Schließschutz und Darstellung |

### 2 · iPhone-UI und 3 · iPad-UI

Je Geräteklasse vier Methoden. Die bestehende isolierte App-Uhr beginnt am 18.10.2030. Die UI verwendet die dazu passenden künftigen Umstellungen. Die festen 2027-Prüfungen laufen unabhängig davon in Auswahl 1.

- `MovieNightPollTimeUITests/testFreshEditorClosesDirectlyAndSpringGapRequiresCorrection` öffnet die echte Erstellung, prüft das fehlende Zonenfeld, das sofortige Schließen und die Korrektur am 30.03.2031.
- `MovieNightPollTimeUITests/testTwoAutumnChoicesSurviveThemeChangeAndAreDistinctAfterPublication` prüft Eingabefokus beim Designwechsel, doppelte UTC-Minute, erneute Wahl nach Änderung, die Veröffentlichung des 27.10.2030 und die beiden Antwortansagen. Aufnahmen bleiben im lokalen Xcode-Ergebnis.
- `AcceptancePlanningUITests/testExplicitDateAdoptionKeepsItsRealIdentityAfterRelaunchAndOpeningItsResult` prüft den bestehenden UTC-Termin vor der Festlegung und nach dem Neustart sowie die unveränderte Ergebnis-ID.
- `MovieNightThemeUITests/testFinalizedDateStaysLockedAndUnsavedFilmFavoriteSurvivesAppearanceChanges` prüft die gebundene Wahl und den Erhalt eines Entwurfs beim Wechsel beider Referenzdesigns.

Pro Lauf bleiben das Rohlog `xcodebuild.log` und das gegebenenfalls erstellte `Tests.xcresult` in einem eigenen Ordner unter `~/TMC-Simulatortests`. Das jeweilige `TMC-Abstimmungen-PR01-<Lauf>-Ergebnis.zip` enthält `Ergebnis.json`. Die Laufnamen sind `unit`, `ui-iphone` und `ui-ipad`. Fehlende oder übersprungene Fälle verhindern einen vollständigen Nachweis. Die 94 bekannten Swift-Warnstellen stammen aus dem Unit-Lauf von Themes PR 12 mit identischem Swift-Ausgangsstand. Der Vergleich erfasst Fundstellen, keine vollständigen Meldungstexte. `testsPassed`, `newSwiftWarningSites` und `reviewNeeded` getrennt prüfen.

## Offene Praxisprüfung

1. Auf schmalem iPhone und iPad mit wechselnder Fensterbreite die Eingaben, das Tippen bei sichtbarer Tastatur, die gespeicherte Antwort, Vergleich, Festlegung und das Ergebnis bis AX5 prüfen. Auf 44 pt große Bedienziele, Umbrüche, erhöhten Kontrast, reduzierte Transparenz und Bewegung achten. Die vier weiteren Presets kurz vergleichen.
2. Mit VoiceOver bei beiden Vorkommen die Reihenfolge von Datum, Versatz und Gerätezeit sowie Auswahlzustand und Antwortwert prüfen. Beim Wechsel Red Carpet ↔ Drive-In in derselben Sitzung Fokus, Eingaben, Position und Schutz des zweiten Fensters prüfen.
3. Auf zwei Geräten mit abweichender Ortszeit in einer isolierten Gruppe einen alten Termin und einen neuen Berliner Termin vergleichen. Offline speichern, Synchronisierung und Neustart prüfen, während der Zulassung das Profil wechseln und eine unbestätigte Speicherung erneut prüfen. Der übernommene Filmabend muss dieselbe UTC-Minute behalten. Eine vorhandene Kalenderkopie und der persönliche Erinnerungswunsch bleiben unberührt.

## Commit

`fix(polls): use Berlin time for new date polls and preserve stored time zones`
