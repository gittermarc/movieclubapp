# TMC-THEMES · PR 04/12 · Club und gemeinsame Navigation

Stand 22.12.2026 · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Referenz, Seite 1](TMC_THEMES_DESIGN/TMC-Themes.pdf) · [PR 03](TMC_THEMES_PR03.md)

## App

- Die fünf nativen Tabs verwenden die vorhandene Darstellung. `AppShellView+Tabs` und `AppShellContextInset` setzen lokale Leistenfarben. Der Weg über `AppShellHeaderView`, `ClubContextHeaderView` und `ContentContextBar` behält den Inline-Titel, genau eine Kontextzeile, die Personen- und Gruppenauswahl sowie die Aktivitätsaktion. Der Drive-In-Punkt nutzt den freien Abstand vor dem Gruppenpfeil und entfällt bei Bedienungshilfengrößen.
- Menü, Suche und geteilte Filmansicht behalten ihre Aktionen und Navigationspfade. Im Suchbereich wird die vorhandene Leistenpräferenz abgestimmt. Das Filmjahr behält seine eigene Leiste. Die Fachinhalte der anderen Tabs und die Details des Filmabends bleiben den folgenden Schritten vorbehalten.
- `ClubHomeTheme` liest die vorhandenen `DisplaySettings`, das wirksame Schema und die lokalen Bedienungshilfen. Red Carpet zeigt opake Bordeauxkarten mit feiner Zierlinie und hellerem Auftakt. Drive-In zeigt den nächsten Abend auf Creme mit Kobaltkontur und einer eigenen Datumsfläche. Bei Plain bleiben die weiteren Abschnitte offen. Eine manuelle Stilwahl wirkt unabhängig von der Preseterkennung. Bei höherem Kontrast oder reduzierter Transparenz entfallen die Farbverläufe.
- Raute und Stern weichen dem echten Titel und nehmen weder Berührungen noch VoiceOver-Fokus an. Status, Vorschlag, Uhrzeit, Zusagen und Antwort stammen aus dem vorhandenen Snapshot. `shell.club.next-night` bleibt das kombinierte Öffnen-Ziel. Der 2:3-Posterplatz, das adaptive Layout, die Bildkennung und die Ladegrenzen bleiben erhalten. Kalender, Roulette und Abstimmungen wechseln bei Platzmangel in die vertikale Anordnung.
- Zum Umfang zählen auch „Für dich“, Entwürfe, offene Antworten, Aktivitätsvorschau und -liste, Insights, Fortschritt, Jahreszugang, Onboarding, Start- und Fehlerzustände. Die vier Slots und ihre Lesereihenfolge bleiben erhalten. Keine Änderung an den Fachmodellen, Live-Diensten, CloudKit, Startfreigabe, Projektgruppen, Targets, Scheme, Testplan oder Messwerkzeugen.

## PR 03 FIX02 und Warnungen

Der eingereichte Stand enthält die Importkorrektur aus PR 03 FIX01. Der damalige Unit-Lauf bestand 43/43 Methoden. Er enthielt 87 Swift-Warnstellen und 16 UIKit-Meldungen zu nicht ausgeglichenen Ansichtsübergängen. FIX02 ist hier enthalten. `AppearancePickerHostingTests` misst die 16 Layoutvarianten mit `UIHostingController.sizeThatFits` ohne Wechsel eines sichtbaren Fensters. Die Wirksamkeit der Korrektur bleibt nativ zu bestätigen.

Der Prüfstarter trennt im Ergebnis `patchWarnings`, `warningSitesOutsideUnitPR03FIX01` und `warningSitesOutsideBothBaselines`. Der zweite Vergleich berücksichtigt zusätzlich den früheren Unit-Lauf von PR 02. Abweichungen können auch bei einer größeren Testauswahl oder verschobenen Zeilen auftreten. UIKit-Meldungen stehen separat unter `logMarkers.unbalancedUIKit`. Ohne Compilerlauf ist keine Aussage über neue native Warnungen möglich.

## Prüfstand

| Status | Prüfung | Ergebnis |
|---|---|---|
| Ausgeführt | Quellvergleich, Swift-Struktur und Importzugriffe | 66 Swift-Dateien, keine zusätzlichen Syntaxbefunde im verwendeten Parser. Konsistente Importzugriffe je Target. Bestehende Projekt- und Werkzeugdateien unverändert. |
| Ausgeführt | Unabhängige sRGB-Nachrechnung | Vier Farbschemavarianten und 39.304 Kombinationen für individuelle Akzente. Primärtasten rund 13,49 zu 1 und 8,27 zu 1. |
| Ausgeführt | Python-Tests der Projektwerkzeuge | 48 Simulator-, 14 Performance-, 15 Empfehlungs- und 21 Filmjahrtests bestanden. |
| Ausgeführt | Prüfstarter mit simulierten Xcode-Antworten | 26 Abläufe mit dem Testinventar des Projekts. Fehler, unvollständige Läufe, Simulatorzuordnung, Sprachbeobachtung und Auswertung geprüft. |
| Ausgeführt | Lieferpaket auf Wegwerfkopien | Vorprüfung, Erstinstallation, Sicherung, Wiederholung, Prüfsummen und Konflikte vor und nach Installation. Zusätzlich Pfadschutz, defekte Lieferung und Rücknahme nach simuliertem Schreibfehler geprüft. |
| Fehlgeschlagen | Lokale Abschlussprüfungen | Keine verbleibenden Fehler. Absichtlich erzeugte Fehlerfälle wurden als solche erkannt. |
| Offen | Xcode und iOS-Simulator | Build, Swift-Typprüfung, neue Warnungen, Unit und Hosting, UI auf beiden Gerätegrößen, echte Vergleichsaufnahmen und Sichtprüfung. Die Arbeitsumgebung hat kein Apple-SDK. |

## Auf dem Mac prüfen

Nach `INSTALLIEREN.command` jeweils `PRUEFEN.command` aus demselben Lieferordner öffnen. Das Scheme `filmfreaks` verwendet Debug, den seriellen Plan `TMC-Deutsch` und explizite `-only-testing`-Kennungen. Die Simulatorsprache bleibt erhalten. Der Starter prüft das gewählte Ziel und vergleicht die vorhandenen Swift-Dateien mit dem Lieferstand.

1. **Unit / Hosting** umfasst 74 Testmethoden in 25 Suites, darunter parametrisierte Prüfungen. Schwerpunkte sind `ClubHomeDashboardLayoutTests`, `ClubHomePosterHeroLayoutTests`, `ClubHomeSupportingLayoutTests`, `ContentActivitySourceBindingTests`, `ClubHomeThemeTests`, `ClubHomeThemeHostingTests` und `AppShellAppearanceTests`. Die Auswahl enthält die Darstellungsregressionen aus PR 01–03 einschließlich FIX02. Der Host wechselt nur die Fläche bei offenem Statistik-Tab und prüft Mitglied, Kontext, Task-Starts und Aktualisierungsgrenzen.
2. **UI iPhone** umfasst 18 Fälle. Fünf neue Club-Vergleiche ergänzen die bestehenden Prüfungen zu adaptiver Darstellung, Poster, Kontext und Navigation.
3. **UI iPad** umfasst 28 Fälle. Ein großes iPad im Vollbild verwenden. Die Auswahl enthält die Spaltenwechsel, echte Rotation und `AppShellAdaptiveNavigationUITests`. Die Tests benötigen im Querformat mindestens 900 pt Fensterbreite und 720 pt Club-Inhalt.

Die früher aufgeschobenen UI-Abnahmen der Presetauswahl und des Prozessneustarts bleiben separat offen. Die UI-Auswahl in diesem Paket ist auf Club und Navigation ausgerichtet.

## Vergleich und Sichtprüfung

Die isolierte Debug-Szene mit `-club-home-display` wechselt die zwei echten Presets im selben Fenster. Nur diese Testszene erhält die Bedienelemente für den Vergleich. Die Prüfpunkte umfassen die aktive Gruppe und Person, Tab, Navigation, vier Slot-Identitäten, Aufgaben, Bildanfragen, Aktualisierungen und Schreibbelege. Leerer, laufender, gestörter und begonnener Zustand, fehlender Vorschlag, defektes Bild sowie Öffnen und Rückkehr werden mit lokalen Daten geprüft.

Die UI-Tests hinterlegen bei Erreichen der jeweiligen Szene dauerhafte Anhänge in `Tests.xcresult`. Je Motiv heißen sie `TMC-Themes-PR04-redCarpet-Club` und `TMC-Themes-PR04-driveIn-Club`. Weitere Szenen ersetzen das letzte Wort durch `Schmal-AX3-Kontrast-Posterfehler`, `Schmal-AX3-Kontrast-Aktion`, `Begonnen-OhnePoster`, `KeinTermin`, `Antworten` und `Aktivitaet`. Auf dem iPad kommen `iPad-Breit` und `iPad-Schmal` hinzu.

Bei der Sichtprüfung auf lesbaren langen Text, Platz für die Motive, echten Posterbeschnitt, Hintergrund hinter dem Inset, Material, Verläufe und native Leisten achten. VoiceOver-Reihenfolge und gedrückte Zustände zusätzlich am Gerät prüfen. Die Bilder entstehen erst beim UI-Lauf. Das jeweilige Ergebnis-ZIP unter `~/TMC-Simulatortests` enthält die Auswertung in `Ergebnis.json`. Buildprotokoll und Aufnahmen verbleiben im lokalen Laufordner.

## Commit

`feat(club): apply cinema themes to the native shell and movie night dashboard`
