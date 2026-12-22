# The Movie Club · Abstimmungen 02/13 · Kalender und Startzeiten

Stand 22.12.2026 · App, Target und Scheme `filmfreaks` · iOS 26 · Swift 5

## Ausgangspunkt und Umfang

Der Swift-Bestand des eingereichten Projekts stimmt mit der Prüfsumme des eingereichten PR-01-Unit-Laufs überein. Dieser frühere Lauf auf dem iPhone 17 Pro mit iOS 26.5 bestand mit 212/212 Methoden in 48 Suiten und 231 Ausführungen. Die 93 Swift-Warnstellen dieses Stands dienen als Vergleich. Die vertagten UI-Läufe aus PR 01 bleiben offen.

Die [Gestaltung](TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf) liegt unverändert außerhalb der Targets. Seite 1 liefert Kalender, gemeinsame Uhrzeit und Einzelzeiten. Seiten 6 und 7 geben Orientierung für Bedienrückmeldung, Lesbarkeit und den Übergang zur Veröffentlichung. Die Regeln stehen im [Vertrag zur Kalenderauswahl](../Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#kalenderauswahl-ab-abstimmungen-pr-02).

- „Wann habt ihr Zeit?“ öffnet den laufenden Planungsmonat mit null ausgewählten Tagen. Die Standardzeit ist 20:00 Uhr. Frühere Tage sind gesperrt. Heute bleibt für spätere Zeiten erreichbar. Tage mit mehreren Zeiten führen in die chronologische Liste. Dort lässt sich jeder Vorschlag über seine eigene UUID ändern oder entfernen.
- Das Monatsraster beginnt montags. Bei 320 pt oder großer Schrift erscheinen sämtliche Monatstage in einer Liste. Raster und Liste verwenden dieselbe reine Monatsberechnung über `MonthGridBuilder`. Die gefilterte Agenda und die Einfachauswahl bestehender Filmabende bleiben unverändert.
- 19:00, 19:30 und 20:00 sind direkt wählbar. „Andere“ und die Terminzeilen öffnen native Auswahlen für Stunde und Minute. Bei Accessibility-Schriftgrößen ersetzen Menüs die Räder. Für die Terminauswahl ist keine Tastatur nötig.
- Stunde und Minute gelangen als Zahlen in die strikte Zeitauflösung von PR 01. Dadurch bleibt etwa 02:30 auch in einer Zeitlücke unverändert, bis der Nutzer korrigiert. Bei mehrfach vorkommenden Zeiten sind beide tatsächlichen UTC-Versätze wählbar. Eine Änderung der Minute oder Stunde löscht die vorläufigen Entscheidungen.
- Änderungen werden zunächst auf einer Kopie geprüft. Kollision, dreizehnter Vorschlag, verstrichene Zeit, Lücke oder fehlendes Vorkommen lassen die bisherigen Optionen und die gemeinsame Startzeit vollständig bestehen. Die Korrektur nennt den Tag. Abbrechen verwirft ausschließlich die offene Zeitwahl.
- „Uhrzeit ändern“ macht einen Vorschlag unabhängig, auch bei gleichem Zahlenwert. „Weitere Uhrzeit hinzufügen“ ergänzt eine weitere Einzelzeit. „Gemeinsame Zeit übernehmen“ bestätigt im gemeinsamen Editor die neue Startzeit oder bindet im Einzelzeiteditor die betreffende Ausnahme wieder an die aktuelle Startzeit.
- Blättern erzeugt keinen Schließschutz. Ein geänderter gemeinsamer Standard bleibt auch ohne Termine eine Eingabe. Titel, Notiz, Auswahlen, offene Zeitwahl und laufender Auftrag bleiben im ursprünglichen Fenster geschützt. Die ursprüngliche Zulassung bleibt maßgeblich, auch nach A → B → A. Nach einer unklaren Speicherung verwendet „Speicherung prüfen“ denselben Auftrag mit denselben IDs.
- Das Formular veröffentlicht weiterhin mit Titel und optionaler Notiz. Es prüft zwei bis zwölf verschiedene künftige UTC-Minuten. Die Speichergrenze liest die injizierte Uhr nach der Zulassung erneut. Erfolgreich angenommene lokale Aufträge mit offener Synchronisierung bleiben entsprechend gekennzeichnet.

Es gibt keine Änderungen an Projektdatei, Scheme, Testplan, Persistenz, CloudKit, Kalenderkopien, Erinnerungen, Poll-Nutzlasten oder Refresh. Die bisherige Planungszone und UTC-Minuten veröffentlichter Inhalte bleiben erhalten. Automatischer Titel, eigene Einladung, separate Vorschau und geänderte Navigation nach Veröffentlichung gehören zu PR 03.

## Prüfstand

### Bestanden

| Prüfung in der Arbeitsumgebung | Ergebnis |
|---|---|
| Swift-Syntax | Alle 29 neuen oder geänderten Swift-Dateien mit Tree-sitter Swift geparst. Keine Syntaxfehler im Parser. Die Typprüfung ist offen. |
| Quellabgleich | 16 App-, 8 Unit-/Hosting- und 5 UI-Testdateien. Keine alten Datum-/Uhrzeilen, positionsbasierten Entwurfszugriffe oder alte Hinzufügen-Kennung im aktiven Formular und seinen Testhilfen. Testnamen und Kennungen der Kalender-, Zeit- und Veröffentlichungswege abgeglichen. |
| Kalender-Gegenrechnung | Mit Python `calendar` und `zoneinfo` sämtliche 84 Monate von 2026 bis 2032 samt Wochentagen, Montagsoffsets, Leerplätzen und 20-Uhr-Zeitpunkten geprüft. Die drei Freitage 2027 und 2031 sowie die Minutenabstände der Ausnahmen stimmen. |
| Zeit-Gegenrechnung | 120 fehlende Berliner Ortsminuten im Frühjahr 2027 und 2031, 180 wiederholte Minuten im Herbst 2026, 2027 und 2030, jeweils eine Stunde Abstand. Für den 31.10.2027 um 02:30 ergeben sich die UTC-Minuten 30 415 710 und 30 415 770. Schalttag, Reise über Mitternacht, UTC 1970 und die Versatzberechnung für alle Minuten 2027 in Berlin, New York und Lord Howe stimmen mit der unabhängigen Referenz überein. |
| Vorhandene Python-Tests | 48/48 mit `python3 -B -m unittest discover -s Tools/TMCSimulator/tests` im Projekt. |
| Paket und Wegwerfkopien | 13 Installer- und 31 Prüfstart-Checks, insgesamt 44/44. Bash-Syntax, Archiv und Dateiprüfsummen geprüft. Vorprüfung, Konflikt, Wiederholung, Sicherung und erzwungene Rücknahme sowie alle drei Prüfmodi getestet. Für Xcode, Simulatoren und Ergebnisbäume kamen simulierte Antworten zum Einsatz. Auch falsches Ziel, fehlende, übersprungene und wiederholte Tests sowie eine zusätzliche Swift-Warnstelle wurden erkannt. |

### Fehlgeschlagen

Kein offener Fehler in den ausgeführten Prüfungen. Die absichtlich ausgelösten Abbrüche der Installations- und Auswertungstests wurden nur bei erwarteter Fehlermeldung und korrektem Zustand als bestanden gezählt.

### Nicht ausgeführt

Die Arbeitsumgebung bietet weder den Swift-Compiler noch Xcode, Apple-SDKs oder iOS-Simulatoren. Für PR 02 stehen Typprüfung, Build, Unit-, Hosting- und beide UI-Läufe einschließlich echter Warnungsanalyse aus. Die Gegenrechnungen prüfen die Referenzwerte unabhängig vom Swift-Code. Aussagen über tatsächliche Bildschirmdarstellung, VoiceOver oder Geräteleistung erfordern die nativen Prüfungen.

## Auswahl für den Mac

`PRUEFEN.command` verwendet das vorhandene Scheme `filmfreaks`, Debug und `TMC-Deutsch.xctestplan`. Es nutzt einen vorhandenen Simulator ab iOS 26 und startet seriell. Es liest die Sprachreihenfolge und verändert sie nicht. Die vollständige Methodenliste und die erwarteten Varianten stehen im Lieferordner in `Pruefung/Auswahl.json`. Der Starter vergleicht sie mit den Quellen und dem jeweiligen xcresult.

| Wahl | Erwartete Auswahl | Schwerpunkt |
|---|---|---|
| 1 · Unit und Hosting | 229 Methoden in 53 Suiten, 253 Ausführungen einschließlich Varianten | Alle `MovieNightPoll*`-Suiten, `AcceptancePollClockTests`, `AcceptancePlanningJourneyTests`, `MonthGridIdentityTests`, `MovieNightFilmPollDateSurfaceIsolationTests`, `MovieNightThemeTests` und `MovieNightThemeHostingTests`. |
| 2 · iPhone | 10 UI-Methoden in 4 Suiten | Fünf Erstellwege und fünf bestehende Kalender-, Darstellungs- und Festlegungsfälle. |
| 3 · iPad | 10 UI-Methoden in 4 Suiten | Gleiche Auswahl auf dem iPad, einschließlich erzwungener schmaler Breite. |

`MovieNightPollFormDraftTests`, `MovieNightPollFormModelTests`, `MovieNightPollSelectionTests` und `MovieNightPollSharedTimeTests` prüfen leere Eingabe, 0/1/2/12/13 Vorschläge, 8./15./22. Januar 2027 vor kontrollierter Uhr, 19:30 am 15., 20:15 zusätzlich, Rückbindung, doppelte Ortszeiten über mehrere Jahre, atomare Korrektur, Abbruch, Schließschutz, Gruppenwechsel und Speicherung. `AcceptancePollClockTests` prüft die echte Speichergrenze mit historischer UTC-Uhr, den Ablauf vor dem Speichern und beide Herbstminuten nach Neustart. `MovieNightPollCalendarTests`, `MovieNightPollCalendarHostingTests` und `MovieNightPollTimeHostingTests` prüfen Tagesidentitäten, vollständige Monate, Darstellung bei Breitenwechsel, Reisezeit und beide Referenzpresets bis AX5.

### UI-Methoden je Gerätefamilie

| Suite | Methode |
|---|---|
| `AcceptancePlanningUITests` | `testExplicitDateAdoptionKeepsItsRealIdentityAfterRelaunchAndOpeningItsResult` |
| `MovieNightAdaptiveUITests` | `testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges` |
| `MovieNightAdaptiveUITests` | `testCalendarMonthActionsStayReachableWithMaximumTextOpaqueSurfacesAndContrast` |
| `MovieNightAdaptiveUITests` | `testNarrowAccessibilityAgendaSelectsAnEmptyDayWithoutChangingContext` |
| `MovieNightPollTimeUITests` | `testFreshEditorClosesDirectlyAndSpringGapRequiresCorrection` |
| `MovieNightPollTimeUITests` | `testNarrowAX5ListsEveryDayAndKeepsSelectionWhenResizing` |
| `MovieNightPollTimeUITests` | `testThirteenthDayShowsCorrectionWithoutChangingTheTwelveSelections` |
| `MovieNightPollTimeUITests` | `testThreeFridaysKeepSharedAndIndividualTimesAcrossMonthAndYear` |
| `MovieNightPollTimeUITests` | `testTwoAutumnChoicesSurviveThemeChangeAndAreDistinctAfterPublication` |
| `MovieNightThemeUITests` | `testFinalizedDateStaysLockedAndUnsavedFilmFavoriteSurvivesAppearanceChanges` |

Die feste UI-Uhr beginnt am 18.10.2030. Die Bedienfälle verwenden den 27.10.2030, die Freitage 3./10./17. Januar 2031 und den 30.03.2031. Der Zeitwechseltest veröffentlicht über das Formular und speichert zwei getrennte Antworten.

### Offene Geräteprüfung

1. Auf schmalem iPhone und iPad mit veränderlicher Fensterbreite prüfen, dass alle Tage erreichbar sind und keine Schaltfläche vom unteren Balken überdeckt wird. Mit 320 pt und AX5 zwei Tage und eine Ausnahme ohne Tastatur wählen. Mehrere Einträge an einem Tag gezielt entfernen. Auch das Scrollen neben beiden Rädern prüfen.
2. Heute nach 20:00 eine spätere gültige Minute wählen. Zeitlücke korrigieren, beide Herbstvorkommen anhören und bei geändertem Wert erneut entscheiden. Auf Reisen das sekundäre Datum mit Tageswechsel prüfen.
3. Alle sechs Presets durchgehen. In Red Carpet und Drive-In zusätzlich Fokus im Titel, Position, Monat, Auswahl und offene Zeitwahl beim Wechsel prüfen. VoiceOver, erhöhten Kontrast, reduzierte Transparenz und Bewegung einbeziehen.
4. In zwei Fenstern Handoff und geschützte Eingaben einschließlich Gruppen- und Profilwechsel testen. Bei unklarer Speicherung denselben Auftrag prüfen. Lokale Annahme mit offenem Sync, Neustart und anschließende Synchronisierung im getrennten Geräteversuch bestätigen.

Jeder Lauf bewahrt unter `~/TMC-Simulatortests` sein Rohprotokoll und das erzeugte xcresult auf. Das zugehörige `TMC-Abstimmungen-PR02-<Lauf>-Ergebnis.zip` enthält `Ergebnis.json`. Fehlende Fälle, übersprungene Tests, unerwartete Wiederholungen, Swift-Warnstellen gegenüber PR 01 und Laufzeitmeldungen getrennt prüfen. Ein bestandener Testlauf kann noch offene Warnungen enthalten.

## Commit

`feat(polls): select multiple calendar days and edit shared or individual start times`
