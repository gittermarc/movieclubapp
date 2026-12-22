# TMC-THEMES · PR 01/12 · Farbpaletten und Kontrastregeln

22.12.2026 · filmfreaks · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Originalentwurf](TMC_THEMES_DESIGN/TMC-Themes.pdf)

## Lieferstand

Die Farbgrundlage liegt unter `filmfreaks/Settings/DisplaySettings/Appearance`. Die synchronisierten Gruppen binden die neuen Swift-Dateien ein. Alle bisherigen Swift-Dateien, die vier Presets, Speicherwege, die Live- und Testwurzeln sowie Target, Scheme, Testplan und Messwerkzeuge sind unverändert. PR 02 übernimmt die Speicherung und die Wurzeln, PR 03 die sichtbare Auswahl.

- `AppearanceSwatches` trennt stabile Stilkennungen und sRGB-Werte von SwiftUI. Für den jeweils anderen Modus wurden Bordeaux hell und Kobalt dunkel ergänzt. Die Farbwerte aller Varianten stehen im Vertrag.
- `AppearancePalette` liefert semantische Flächen, Beschriftungen, Tasten- und Auswahlpaare, funktionale Konturen und separate Schmuckrollen. Der Reader verwendet die wirksame Umgebung und die bestehenden Accessibility-Overrides.
- `DisplaySettings+AppearancePalette` liest die vorhandene Instanz. Der Standardpfad verwendet Systemrollen, Material und Tint-Helfer. Die neuen Paletten verwenden deckende Karten. Die funktionale Trennlinie wird unter erhöhtem Kontrast oder bei reduzierter Transparenz opak.
- `AppearanceAccentContrast` leitet bei expliziter manueller Akzentwahl ein lesbares Paar ab. Der Eingabewert bleibt erhalten. Der Wechsel zwischen den Schemata erfordert weder eine zweite Settings-Instanz noch ein Zurückschreiben.
- Das PDF liegt bytegleich außerhalb der Targets. Die App übernimmt daraus keine Illustrationen, Filmdaten oder Werbeschriftzüge.

## Hier ausgeführt

| Prüfung | Ergebnis |
|---|---|
| Swift-Syntax der acht neuen Dateien mit Tree-sitter | Ohne gemeldeten Syntaxfehler. Keine Typprüfung. |
| Unabhängige sRGB-Gegenrechnung aus den vier Wertetabellen | Text, Konturen und Primärpaare erfüllen die Ziele. Transparente Trennlinien wurden je Fläche in linearem und kodiertem sRGB zusammengesetzt. |
| Rechnerisches Modell für individuelle Akzente | 17 × 17 × 17 Eingabefarben je Palette und Kontraststufe, insgesamt 39.304 Kombinationen. Die Modellrechnung hält die Ziele von 4,65 und 7 zu 1 ein. |
| Vorhandene Python-Tests unter Tools | 48 TMCSimulator, 14 TMCPerformance, 15 TMCRecommendations und 21 TMCYearInReview bestanden. |
| Installation auf Wegwerfkopien | Vorprüfung, Sicherung, Dateivergleich, wiederholte Installation und Schutz lokaler Änderungen geprüft. Zusätzlich fehlerhafte Pfade, Links, Paketfehler und Rücknahme bei simuliertem Schreibfehler geprüft. |
| Prüfstarter | Kennungen aus dem Projekt geprüft. Mit simulierten Xcode-Antworten unter anderem fehlende, zusätzliche, doppelte, fehlgeschlagene und übersprungene Tests, Warnungszuordnung, Sprachbeobachtung und Ergebnis-ZIPs geprüft. |

| Schema | Primärtaste | Kleinster Textkontrast auf regulären Flächen | Schwächste funktionale Trennlinie |
|---|---:|---:|---:|
| Red Carpet dunkel | 13,49 | 6,23 | 4,75 |
| Bordeaux hell | 9,26 | 6,23 | 3,21 |
| Drive-In hell | 8,27 | 5,81 | 3,12 |
| Kobalt dunkel | 9,94 | 6,38 | 5,85 |

Alle Werte sind Verhältnisse zu 1 aus der Gegenrechnung. Die native Messung löst die SwiftUI-Farben im Test auf.

**Fehlgeschlagene lokale Prüfungen** — Keine im abschließenden Lauf. Erwartete Abbrüche bei Konflikten und künstlichen Fehlern zählen als Negativtests.

**Neue Warnungen** — In den lokalen Prüfungen wurden keine neuen Projektwarnungen festgestellt. Swift-Compiler-, UIKit- und Simulatorwarnungen sind noch nicht bewertet. Der Prüfstarter trennt Fundstellen in gelieferten Swift-Dateien von anderen Warnstellen. Eine Zuordnung zur Datei belegt allein noch keine neue Warnung gegenüber dem Vorgängerstand.

## Noch offen auf dem Mac

Kein Apple-SDK und kein Xcode auf dem Prüfhost. Der native Build, die folgenden Tests und die Sichtprüfung stehen aus. Keine native Freigabe.

1. Im Lieferordner `PRUEFEN.command` starten und **1 · Unit / Hosting** wählen. Das sind 21 Testmethoden in acht Suites. Der Archivtest mit zwei Eingaben kann zusätzliche Einzelergebnisse ausgeben.
   - Acht neue Methoden in `AppearancePaletteTests`, `AppearanceContrastTests` und `AppearancePaletteHostingTests`. Die Tests unter `filmfreaksTests/Settings/Appearance` prüfen Originalwerte, beide Schemata und Kontraststufen, reduzierte Transparenz, alle vorhandenen Akzente, die Rückkehr zum Ausgangsmodus und den Wechsel in einem isolierten SwiftUI-Host. `AppearanceColorProbe` wertet die aufgelösten Farben unabhängig von der produktiven Berechnung aus.
   - Regression über `AppearancePresetRatingModeTests`, `TransientDisplaySettingsTests`, `DisplaySettingsArchiveTests`, `DisplaySettingsHydrationTests` und `YearInReviewStoryContrastTests`. Keine Übernahme der Jahresfarben.
2. Danach separat **2 · UI** wählen. Zwei bestehende Fälle aus `DisplaySettingsRelaunchUITests` prüfen Jahresanzeige und lokale Testpräferenzen. Ein Fall aus `AppShellSettingsTabUITests` prüft die Einstellungsnavigation. Die Starter verwenden explizite Filter und die isolierten Projekt-Fixtures.
3. Je Lauf einen verfügbaren iOS-Simulator ab iOS 26 auswählen. Der Starter verwendet Debug und den seriellen Plan `TMC-Deutsch`. Sprachreihenfolge und CFPreferences-Hinweise werden getrennt erfasst. Ein Ergebnis-ZIP je Lauf liegt im jeweiligen Unterordner von `~/TMC-Simulatortests`. Rohprotokoll und vorhandenes xcresult bleiben dort lokal.
4. Manuell in Darstellung die vier bisherigen Presets sowie eine eigene Kombination stichprobenartig prüfen. Es gibt noch keine Auswahl für Red Carpet oder Drive-In. Später Fotos, Verläufe, Material, Fokus, gedrückte Zustände und Erkennbarkeit der Auswahl auf realen Oberflächen separat sichten.

## Commit

`feat(appearance): define Red Carpet and Drive-In palettes with tested contrast pairs`
