# TMC-Abstimmungen · PR 03/13 · Einladung und Prüfung vor dem Veröffentlichen

Stand 22.12.2026 · App, Target und Scheme `filmfreaks` · iOS 26 · Swift 5

## Ausgangspunkt und Umfang

Die 2.838 Swift-Dateien des eingereichten Projekts stimmen mit dem bestandenen Unit-Lauf nach PR 02 FIX01 überein. Die gemeinsame SHA-256-Prüfsumme lautet `da955f94f4244b610d48b37ec86479432ce92d4bfe20d189f01e13f3c86242e8`. In diesem **früheren** Lauf auf dem iPhone 17 Pro mit iOS 26.5 bestanden 229 Methoden mit allen 253 Ausführungen. Die 60 gemeldeten Swift-Warnstellen waren aus PR 02 bekannt.

Für die Gestaltung gelten die Seiten 6, 1, 3 und 7 der [Vorlage](TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf). Die PDF liegt unverändert außerhalb der Targets. Das Änderungspaket enthält nur neue und geänderte Projektdateien. Es benötigt keine Änderung an Projekt, Scheme, Testplan, Persistenz oder CloudKit-Schema.

## Was die Runde sieht

- Bei zwei bis zwölf verschiedenen künftigen Terminen öffnet „Termine prüfen (n)“ die eigene Vorschau. Die Einladung steht über den sortierten Zeiten. Die bestehende Zeitdarstellung zeigt Ortsdatum, Gerätezeit bei Abweichung und beide Offsets einer wiederholten Stunde. „Termine ändern“ behält Kalenderposition, Monat, Minuten, Ausnahmen und IDs.
- Innerhalb eines Monats und Jahres lautet der Titel etwa „Filmabend im Januar“, sonst „Nächster Filmabend“. Die neutrale Vorgabe einer Filmfrage lautet „Filmwahl“. Mit Zielabend wird daraus beispielsweise „Filmwahl am 9. Januar“ in der für diesen Abend angezeigten Zeitzone. Eine separate Filmvorschau folgt in PR 07. Die bisherige Bestätigung der Kandidaten bleibt erhalten.
- Der beschriftete Stift öffnet „Deine Einladung“. Eine Notiz lässt sich separat ergänzen. Wer nur die Notiz bearbeitet, behält die Automatik. Ein eigener Titel hat Vorrang, auch wenn er genau dem Vorschlag entspricht. Nur neue Fragen bieten „Vorschlag verwenden“ an. Bestehende Fragen behalten den gespeicherten Titel und die ursprüngliche Unterscheidung zwischen fehlender und leerer Notiz.
- Abbrechen verwirft die lokale Textkopie. „Übernehmen“ aktualisiert nur den Entwurf. Die gemeinsame Prüfung über `MovieNightPoll.validateText` akzeptiert höchstens 80 bzw. 1.000 Swift-Zeichen, ohne Kürzung oder Verlust der Zeilenumbrüche. Zähler erscheinen ab 68 bzw. 850 Zeichen. Eine leere oder ausschließlich aus Leerraum bestehende Überschrift ist ungültig.
- Erst „Abstimmung veröffentlichen“ sendet den gespeicherten Textvorschlag oder den eigenen Titel mit den geprüften Optionen. Nach lokaler Annahme öffnet sich die eigene Frage. Alle Antworten sind zunächst offen. Ohne Cloud-Bestätigung bleibt die ausstehende Synchronisierung der Frage sichtbar. Zurück führt zur Liste.
- Änderungen an bestehenden Fragen bleiben an den berechtigten Ersteller und die ausdrücklich geprüfte Ausgangslage gebunden. Der bestätigte Abbruch der Abstimmung ist eine eigene Aktion. Die spätere Abendnotiz enthält den Titel und bei vorhandener Notiz zwei Zeilenumbrüche gefolgt vom vollständigen Notiztext.

## Sicherheit des Übergangs

`MovieNightPollCreateModel` hält dieselben Identitäten vom Kalender bis zum Speicherbeleg. Der Store prüft Uhr, Autorisierung und Quelle erneut, auch nach Wartezeiten. Das Ergebnis von `performPoll` benennt den Auftrag. `takePublishedPoll()` sucht die Frage mit `model.pollID` in der ursprünglichen Gruppe. Es prüft die Übereinstimmung mit Auftrag, Beleg, Mitglied, Aktivierung und reservierter Ergebnis-ID. Nur eine eindeutige aktuelle Projektion erlaubt den einmaligen Austausch im vorhandenen Listenhost. Bei fehlender Projektion bleibt der Rückweg zur Übersicht ohne erneutes Senden. Fehler, Rechteverlust, A → B → A und ungeklärte Konflikte öffnen kein Detail.

Der Kalender bleibt montiert, während VoiceOver und Berührungen ausschließlich die Vorschau erreichen. Ein offener Texteditor schützt seine Kopie über die bestehende Fensterregistrierung. Bei Quellenverlust bleibt die geöffnete Eingabe erhalten. Wiederholungen nach Speicherfehler verwenden denselben Auftrag. Es gibt keine automatische Stimme, keinen vorzeitig angelegten Filmabend, keine neue Refreshlogik und keine Änderung an Kalenderkopien oder Erinnerungen. Der Umbau der Antwortoberfläche ab PR 04 bleibt ausgegrenzt.

## Testauswahl für den Mac

Die vollständige Liste aller Methoden und Varianten steht im Lieferordner in `Pruefung/Auswahl.json`. `PRUEFEN.command` startet pro Aufruf genau eine Auswahl mit dem Scheme `filmfreaks` und dem Testplan `TMC-Deutsch.xctestplan`, seriell auf einem vorhandenen Simulator ab iOS 26. Für UI einen bereits deutschsprachigen Simulator wählen. Die Systemsprache bleibt unverändert.

| Wahl | Sollumfang | Schwerpunkte |
|---|---|---|
| 1 · Unit und Hosting | 323 Methoden, 83 Suiten, 372 Ausführungen | Alle 229 bisherigen Methoden, Filmabstimmungen, Fensterübergabe und neue Einladungsfälle |
| 2 · iPhone-UI | 15 Methoden | Kalender bis eigene Antwort, Korrektur, Tastatur, Abbruch, Doppeltipp, Annahme, Neustart und Filmweg |
| 3 · iPad-UI | 15 Methoden | Dieselbe Auswahl mit adaptiven Breiten und iPad-Bedienung |

Die zentralen Prüfungen umfassen `MovieNightPollFormDraftTests` (10), `MovieNightPollFormModelTests` (10), `MovieNightPollCloseProtectionTests` (9), `MovieNightPollPublicationTests` (3), `MovieNightPollInvitationHostingTests` (2), `FilmPollCreationSurfaceTests` (5), `FilmPollInformationSurfaceTests` (6) und `AcceptancePollClockTests` (4). Sie prüfen unter anderem Emoji-Grenzen, Monats- und Jahreswechsel, manuell identische Titel, Wechsel des Zielabends, Entwurfsschutz, ablaufende Termine, wiederholte Uhrzeiten, Konflikte, leere Alt-Notizen und uneindeutige Projektionen. Die Hostingtests verwenden alle Presets, 288, 508 und 720 pt Inhaltsbreite sowie den Fokus im geöffneten Editor bei einem Wechsel von Red Carpet zu Drive-In.

Die UI-Auswahl kombiniert `MovieNightPollTimeUITests` (8), `MovieNightAdaptiveUITests` (3), `MovieNightRecommendationsUITests` (2), `AcceptancePlanningUITests` (1) und `MovieNightThemeUITests` (1). Der Fall `testSuggestedInvitationCorrectsDatesAndDoubleTapPublishesOnePendingPollWithoutKeyboard` prüft mit echten Formularen eine lokale Annahme samt ausstehendem Journal, genau einen neuen Auftrag, eine Poll-ID, eine Ergebnis-ID, null Stimmen und null neu angelegte Abende. Ein Neustart öffnet dieselbe isolierte Testsitzung. Die Debug-Simulatorphase `poll-invitation` verwendet den vorhandenen Store und dessen Warteschlange ohne Live-Dienste oder automatischen Versand. Sie liefert keinen Nachweis für eine erfolgreiche CloudKit-Übertragung.

## Prüfstand dieser Lieferung

### Bestanden

- Abgleich des Ausgangsprojekts mit dem eingereichten FIX01-Ergebnis und allen 29 damals gelieferten Swift-Dateien. Die PDF stimmt byteweise mit der Vorlage überein.
- Swift-Syntaxanalyse der 41 geänderten oder neuen Swift-Dateien mit Tree-sitter. Keine Syntaxfehler. Abgleich der umgestellten Kennungen, der drei Editoreinstiege und der unveränderten Domain-, Store- und Festlegungsdateien.
- Unabhängige Referenzprüfung mit Python `zoneinfo` für Berlin, New York, Jahresgrenze, die drei Freitage im Januar 2031 und beide Zeitwechsel der Testjahre. Unicode-Prüfung mit Perl für 80/81 und 1.000/1.001 Grapheme und Abgleich der Zählerschwellen.
- `python3 -B -m unittest discover -s Tools/TMCSimulator/tests` mit 48 erfolgreichen Tests.
- Wegwerfkopien mit 14 Installer-Prüfungen einschließlich Vorprüfung, falschem Projektstand, verlinkten Pfaden, Konflikt, Sicherung, Wiederholung und erzwungener Rücknahme. 33 weitere Prüfaufrufe für Zielwahl, Quellabgleich, alle drei Modi, Ergebnisarchiv und Fehlerauswertung mit simulierten Xcode-Werkzeugen. Eingespielte Fälle decken fehlende, übersprungene, doppelte und unerwartete Tests, falsches Ziel, Laufzeitmeldungen, Warnungsvergleich und fehlende Ergebnisdaten ab.
- Prüfsummen, Dateiinventar, ausführbare Starter, Python- und Shellsyntax sowie Ausschluss von Secrets und Buildprodukten im Lieferpaket.

### Fehlgeschlagen

Keine offenen Fehler in den hier ausgeführten Prüfungen. Die simulierten Fehlerfälle prüften die Erkennung und die sichere Rücknahme.

### Nicht ausgeführt

Die Arbeitsumgebung ist Linux ohne Swift-Compiler, Xcode, iOS-SDK oder Simulator. Für PR 03 liegen weder ein nativer Build noch Unit-, Hosting- oder UI-Ergebnisse vor. Neue Compilerwarnungen sind noch nicht beurteilbar. Die Prüfung beginnt mit Wahl 1. Beide UI-Läufe bleiben wie vereinbart zurückgestellt.

Offen bleiben insbesondere die visuelle Prüfung auf schmalem iPhone und iPad mit variabler Fensterbreite, AX5, VoiceOver-Reihenfolge und Fokus, Bildschirmtastatur, erhöhter Kontrast, reduzierte Transparenz und Bewegung, zwei Fenster mit parallelem Bewertungsentwurf sowie reale Offline-/CloudKit-Übergänge. Red Carpet und Drive-In dienen als visuelle Referenzen.

## Installation und Ergebnis

Das entpackte Paket außerhalb der Targets belassen. `INSTALLIEREN.command` öffnen und bei Bedarf den Ordner mit `filmfreaks.xcodeproj` ins Terminal ziehen. Die Sicherung liegt neben dem Projekt. Anschließend `PRUEFEN.command` starten. Pro Aufruf liegen unter `~/TMC-Simulatortests` das Rohlog und gegebenenfalls `Tests.xcresult`. Für die Auswertung enthält `TMC-Abstimmungen-PR03-<Lauf>-Ergebnis.zip` die Datei `Ergebnis.json`. Der Prüfbericht trennt Testerfolg und Prüfhinweise und vergleicht Swift-Warnstellen mit den 60 Stellen aus FIX01 und zusätzlich den 94 aus PR 02. Die Gegenüberstellung verwendet Datei, Quellzeile und Spalte. Eine neue Meldung an unveränderter Stelle kann denselben Eintrag treffen.

`feat(polls): add editable invitations and review date polls before publishing`
