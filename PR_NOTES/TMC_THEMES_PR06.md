# TMC-THEMES · PR 06/12 · Filmabende, Planung und Abstimmungen

Stand 22.12.2026 · App, Target und Scheme `filmfreaks` · iOS 26

Die Grundlage ist das eingereichte Projekt `TMC-THEMES-PR 06.zip`. Der Swift-Bestand entspricht dem geprüften PR 05. Alle 51 Dateien aus der vorherigen Lieferung stimmen beim Einstieg überein. Die Aufgabenbeschreibung stammt aus Schritt 06 der gespeicherten Zwölfer-Serie. Die [Entwurfsseiten](TMC_THEMES_DESIGN/TMC-Themes.pdf) zeigen Club, Filme und Darstellung. Die Filmabendseiten übernehmen die Rollen aus dem [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md).

## Umsetzung

- `MovieNightPage` und `movieNightList` lesen den effektiven Modus. Ein einzeln gehostetes Formular beobachtet dieselben `DisplaySettings`. Es gibt keinen neuen Fensterwunsch, Store oder Stil als View-ID. Die Materialzweige für Standard, Plain und reduzierte Transparenz bleiben erhalten.
- Kalender und Agenda verwenden für Auswahl, Tageszahl und Ereignismarker zusammengehörende Farben. „Heute“ hat ein eigenes Merkmal. In der Agenda steht das Wort zusätzlich zur Datumsangabe. Red Carpet nutzt Bordeaux und Champagner, Drive-In Creme und Kobalt. Die heutige Datumsfläche weicht der Auswahl, die Kennzeichnung für heute bleibt.
- Die Planung umfasst Vorschlag, Backlog-Auswahl, Filter, Streaming, Roulette-Auswahlen, ruhige Bühne und Gewinnerkarte. Die Anbieterzeile bekommt ihre Palette nur aus der Filmabendauswahl. Die Einstellungen behalten ihre normalen Farben. Filter und Darstellungsprofile bleiben unabhängig.
- Club und Kalendersheet teilen die Detailbereiche für Status, persönliche Planung, Terminfindung, Bearbeitung, Antworten und Abschluss. „Dabei“, „Nein“, „Offen“ und „Erneute Antwort nötig“ haben je ein eigenes Symbol und eine gesprochene Beschriftung. Die gewählte Antwort hat zusätzlich eine sichtbare Markierung. Destruktive Aktionen, Kalendereditor und Systemfreigaben bleiben nativ.
- Bei Termin- und Filmabstimmungen sind Eingabe, aktive Wahl, nicht mehr verfügbare Filme, Stimmenstand, Übernahme und festgehaltenes Ergebnis berücksichtigt. Im Filmabendabschluss bleibt der bestehende Weg zum Bewertungseditor maßgeblich. Alle gefüllten Primäraktionen verwenden weiterhin die gemeinsame Kombination aus Füllung und Schrift. Gesperrte gestaltete Auswahlfelder haben eine gestrichelte Kontur.
- Keine Änderungen an Domänenmodellen, CloudKit, produktiver Persistenz, Wahl der Gewinner, Benachrichtigungsplanung, Fokusregeln, Bewertungsübergabe, Xcode-Projekt, Testplan oder Messwerkzeugen. Die synchronisierten Gruppen erfassen die neuen Swift-Dateien.

## Prüfstand vor der nativen Ausführung

### Ausgeführt und bestanden

- Syntaxvergleich aller 97 neuen oder geänderten Swift-Dateien mit dem Swift-Parser von tree-sitter. Gleiche Zugriffsarten der Imports je Modul und Target. In den geänderten Filmabenddateien stimmen die vorhandenen 195 UI-Kennungen, 101 Deaktivierungsbedingungen und 20 Primäraktionsanschlüsse im Quellvergleich überein. Auch die geprüften Guards, Task-Schlüssel, Lebenszyklus- und Präsentationsaufrufe sind gleich geblieben.
- Unabhängige numerische Gegenrechnung der vier Paletten, Trennlinien und 39.304 synthetischen Akzentfälle. Für die beiden Primäraktionen in den Originalschemata ergeben sich rund 13,49 zu 1 und 8,27 zu 1. Das tatsächliche Rendering im Apple-Framework ist separat zu prüfen.
- 98 Python-Tests der vier vorhandenen Werkzeuge für Performance, Empfehlungen, Simulator und Filmjahr. Starter gegen die realen Testquellen mit simulierten Apple-Befehlen, 28 Szenarien einschließlich abweichender Geräte, unvollständiger Testergebnisse, Abbruch und Sprachbeobachtung. Zusätzliche Prüfungen für Warnstellen, Fehlermarker und Rücknahme nach einem Schreibfehler.
- Installation aus dem entpackten ZIP auf einer vollständigen Wegwerfkopie einschließlich Vorprüfung, Konflikten vor und nach Einbau, Sicherungsvergleich und Wiederholung. Der Sollstand wird über alle Projektdateien verglichen. Lokale Änderungen an einem Zielpfad führen zum Stopp.

### Fehlgeschlagen

Kein bleibender Fehler in den lokal ausführbaren Prüfungen. Der erste Aufruf der numerischen Gegenrechnung fand die lokale Parserbibliothek nicht. Mit eingebundenem Werkzeugpfad lief die Rechnung vollständig durch. Die statische Prüfung unterscheidet die vorhandenen numerischen Swift-Bereiche in Zeilenlimits von ausgelassenem Code.

### Warnungen und offene Abnahme

- **PR 05 als Vergleich.** 111/111 Methoden in 21 Suites bestanden. Die 97 Swift-Warnstellen waren bereits bekannt. Drei UIKit-Meldungen zu Ansichtsübergängen, zwei als Swift-Argumente erkannte Quellzeilen und zwei unzugeordnete Marker bleiben getrennt. Der alte Bericht enthält kein vollständiges Buildlog zur weiteren Zuordnung.
- **PR 06.** Alle 97 Vergleichszeilen sind noch zuordenbar. Drei liegen in hier bearbeiteten Dateien. `MovieNightDetailSheet+PersonalCalendar.swift` und `MovieNightDetailSheet+PersonalReminder.swift` enthalten die bisherigen Übergabezeilen. In `MovieNightRecommendationControls.swift` verschiebt sich Zeile 75 auf 77. Eine Warnung in einer bearbeiteten Datei kann also schon zuvor vorhanden gewesen sein. Der Starter trennt Warnstellen im Paket von Stellen außerhalb der Referenzen PR 05 und PR 02.
- **Offen.** Apple-SDK, Swift-Typprüfung, Actor-Diagnosen, neue Compiler- und Laufzeitwarnungen, Unit- und UI-Läufe, VoiceOver und Sichtprüfung. Die hiesige Umgebung hat weder Xcode noch einen iOS-Simulator. Frühere vertagte UI-Prüfungen bleiben offen.

## Auf dem Mac

1. `INSTALLIEREN.command` aus dem entpackten Lieferordner ausführen. Die App- und Testordner dienen nur als Installationsziele.
2. `PRUEFEN.command` starten und **1** wählen. Geplant sind 121 Unit- und Hostingmethoden in 34 Suites. 17 Methoden haben zusammen 74 Varianten, insgesamt sind 178 Ausführungen vorgesehen. Die Auswertung zählt die Methoden und kontrolliert die Varianten separat. Enthalten sind `MovieNightThemeTests`, `MovieNightThemeHostingTests`, die vier Layoutschwerpunkte für Planung, Kalenderagenda, Abschluss und Erinnerungen sowie gezielte Regressionen für Bearbeitung, Festlegen, Filter, Roulette, Abstimmungen, Übergabe und Darstellung.
3. Später je einen eigenen Lauf mit **2** für iPhone und **3** für iPad im Vollbild starten. Beide Auswahlen haben je 24 konkrete UI-Methoden aus sieben Klassen. Dazu gehören die fünf neuen `MovieNightThemeUITests`, `MovieNightAdaptiveUITests`, `MovieNightPlanningResponseUITests`, `MovieNightPersonalReminderUITests`, `MovieNightCompletionRatingUITests` und je ein passender Übernahmefall aus `AcceptancePlanningUITests` und `AcceptanceCompletionRatingUITests`.

Der Starter nutzt reale verfügbare Simulatoren, den seriellen Plan `TMC-Deutsch`, das Scheme `filmfreaks` und gezielte `-only-testing`-Kennungen. Die Sprache wird nur beobachtet. Das Ergebnis-ZIP enthält `Ergebnis.json`. Das vollständige Protokoll und `Tests.xcresult` mit Bildanhängen bleiben lokal im jeweiligen Laufordner unter `~/TMC-Simulatortests`.

### Nachweise und Bilder

Die zusätzliche Auswahl `-shell-ui-night-theme` ist auf die isolierte Debug-Shell im Simulator und die vorgesehenen lokalen Szenen begrenzt. Die Tests greifen weder auf echte Kalender noch auf echte Mitteilungen zu. Der Themenwechsel vergleicht unter anderem Termine, Antworten, Stimmen, Filterauswahlen, Vorgangs-ID, Aktualisierungen, lokale Dateien, Kalenderaufbauten, bei vorhandener Testuhr auch Wartevorgänge und bei aktiver Erinnerungsfixture deren Revision, Schreib- und Berechtigungsversuche. Die Zähler lösen selbst keine Aktualisierung aus.

Die fünf neuen Fälle behalten bei vollständigem Durchlauf zehn Bildpaare pro Gerät im Xcode-Ergebnis. Der Name beginnt mit `TMC-Themes-PR06-redCarpet-` oder `TMC-Themes-PR06-driveIn-`.

| Weg | Endungen der Aufnahmen |
|---|---|
| Kalender mit 320 pt und maximaler Schrift → Detail → Antwort → leerer Tag | `Kalender-320-AX5`, `Antwort-AX5`, `Leerer-Tag-320-AX5` |
| Roulette mit einem Kandidaten → ausdrücklicher Vorschlag | `Roulette`, `Vorschlag` |
| Unterbrochener Abschluss → gesperrte Angaben → Fortsetzen → ein Editor | `Abschluss-Fehler`, `Abschluss` |
| Festes Terminergebnis → noch ungespeicherte Filmwahl | `Termin-Ergebnis`, `Filmwahl-Entwurf` |
| Persönlicher Wunsch → Wechsel → gespeicherte Vorlaufzeit | `Erinnerung` |

Für die Sichtprüfung besonders die Lesbarkeit längster Titel, Tagesmarker, gewählter Antworten und gesperrter Felder vergleichen. Bei maximaler Schrift zusätzlich die erreichbaren unteren Aktionen, native Menüs, Fokus und Tastatur prüfen. Fotos, Materialien, Leisten, Übergänge und VoiceOver müssen am gerenderten Ergebnis beurteilt werden.

## Commit

`feat(movie-nights): carry cinema palettes through planning polls and completion`
