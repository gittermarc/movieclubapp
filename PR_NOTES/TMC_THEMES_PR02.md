# TMC-THEMES · PR 02/12 · Speicherung, Wurzeln und Tasten

22.12.2026 · filmfreaks · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Entwurf](TMC_THEMES_DESIGN/TMC-Themes.pdf) · [PR 01](TMC_THEMES_PR01.md)

## Ausgangsstand und Umfang

Die Swift-Dateien im übergebenen PR-02-Projekt entsprechen dem geprüften PR-01-Stand. Der PR-01-Unit-Lauf auf dem iPhone 17 Pro mit iOS 26.5 bestand alle 21 Methoden. Keine Warnstelle betraf die damals gelieferten Dateien. Die drei zurückgestellten UI-Fälle sind für die spätere Prüfung auf dem PR-02-Stand in der neuen UI-Auswahl enthalten.

Blockbuster, Film Noir, Festival Cut und Neon Night bleiben die einzigen sichtbaren Presets. Die zwei neuen Akzentwerte und die Auswahl folgen in PR 03. Alle vier Paletten aus PR 01 sowie die Design-PDF bleiben unverändert.

## Was geändert wurde

| Bereich | Verhalten |
|---|---|
| DisplaySettings | `surfaceStyle` mit dem Schlüssel `DisplaySettings_SurfaceStyle` als Textwahl im existierenden v1-Archiv. Werkseinstellung, frühere Presets und Reset verwenden `standard`. Die exakte Erkennung berücksichtigt die Fläche. Eigene Farb-, Schrift- oder Listenänderungen schalten sie nicht ab. |
| Speicherung | Ausstehende und gespeicherte Werte gehen vor Defaults. Bei fehlendem Eintrag gilt der bisherige Defaults-Weg. Unbekannte oder falsch typisierte Archivwerte ergeben `standard`. Kein Schreiben beim Start. Fehler, Retry, verschachtelte Batchs, Merge und Spiegelung bleiben im bisherigen Archiv. |
| Wurzeln | `movieClubAppearance` beobachtet das tatsächliche DisplaySettings-Objekt von Live-App, Shell-Fixture und Rating-Fixture. Die gestartete App behält ihren Eigentümer in FilmfreaksAppState. ContentRouting verwendet dieselbe Präsentationsgrenze. Mehrfache Farbpräferenzen aus den Einstellungen entfallen. Kein Neuaufbau per ID. |
| Lokale Umgebung | Die Präferenz des Fensters und das wirksame Schema sind getrennt. Der Reader löst abweichende lokale Schemata und Accessibility-Overrides neu auf. Für einzelne Hosts kann die beobachtete Instanz direkt übergeben werden. Ohne Darstellungskontext bleiben Tasten systemgeführt. |
| Flächen und Tasten | Kleine Helfer für Grund, Karte, Text, Auswahl, Haupt- und Nebenaktionen. Die alte Darstellung verwendet die bisherigen Fallbacks. Die neuen Stile verwenden die Rollen aus PR 01 und die vorhandenen Rundungs- und Abstandsmetriken. |
| Aktivität | Die vorhandenen Beobachter und das Modell bleiben unverändert. Ein Zähltest erwartet nach dem gebündelten Farbwechsel dieselbe Projektion. Ein anderer Bewertungsmaßstab muss wieder eine Berechnung auslösen. |

## Prüfung der gefüllten Aktionen

- 34 bisherige Stellen mit `borderedProminent` in 25 Dateien verwenden den gemeinsamen Stil direkt am jeweiligen Control. Darunter sind 33 Buttons und der PhotosPicker. Die ursprüngliche Aktion, Rolle, Beschriftung, Deaktivierung und die Accessibility-Kennung bleiben am jeweiligen Control. Auch die beiden Roulette-Tasten mit lokalem Tint behalten die native Vorgabe im Standardstil.
- Der gemeinsame Stil setzt das Kontrastpaar innerhalb des Labels. Das gilt auch für die elf Ladeanzeigen. Die Bewertungsleiste verwendet die zugehörige Schriftfarbe für den Spinner und behält Weiß als bisherigen Fallback. Bei Druck verstärkt sich die Kontur. Bei Sperre bleibt die Ladeinformation auf der eingelassenen Fläche lesbar.
- Die eigene Exporttaste behält ihre Geometrie und den bisherigen Standardkontrast. In Suche und Vorschlägen sind die gezeichneten Flächen für Backlog, Nachladen und Aktualisieren berücksichtigt. Die native Bewertungs-Wischaktion verwendet einen Tint für weiße Schrift. Die zweite Bewertungsaktion und erneutes Drehen verwenden den Helfer für Nebenaktionen.
- Menüs, destruktive Rollen, Systemdialoge, Rückmeldungen, Skalen, Poster, Story- und Exportinhalte bleiben fachlich eigenständig. Das Story-Kontrastregressionsziel bleibt aktiv. Die Übernahme der Seitenlayouts folgt in den zuständigen PRs.

## Lokal ausgeführt

| Prüfung | Ergebnis |
|---|---|
| Vergleich der Ausgangsquellen mit PR 01 und der Referenz-PDF | Übereinstimmung. Scheme, Targets, Testplan, Messwerkzeuge, Fachmodelle und Live-Dienste unverändert. |
| Swift-Syntax mit Tree-sitter | 56 neue oder geänderte Dateien ohne gemeldeten Syntaxfehler. Keine native Typprüfung. |
| Statische Prüfung der 34 Aktionsstellen | Zuordnung in allen 25 Dateien nachgewiesen. Die einzige verbleibende direkte prominente Systemgestaltung liegt im gemeinsamen Fallback. |
| Unabhängige Kontrastrechnung | Originaltasten rund 13,49 und 8,27 zu 1. Vier Paletten, zwei Kontraststufen und 39.304 modellierte Akzentkombinationen einschließlich der Anpassung für die weiße Swipe-Beschriftung. Die rechnerischen Ziele werden eingehalten. |
| Bestehende Python-Werkzeugtests | 48 TMCSimulator, 14 TMCPerformance, 15 TMCRecommendations, 21 TMCYearInReview bestanden. |
| Installer auf Kopien | Vorprüfung, Erstinstallation, Sicherungsdaten, vollständiger Bytevergleich und erneuter Aufruf geprüft. Konflikte vor und nach Installation bleiben erhalten. Separate Negativtests für Links, ungültige Pfade, manipulierte Lieferdateien und erzwungenen Schreibfehler mit Rücknahme. |
| Prüfstarter mit simulierten Xcode-Antworten | 21 Prüfungen einschließlich Auswahl, fehlender Argumente, Wiederholungen, Simulatorabgleich, Abbruch, Diagnose 72 und ZIP-Ausgabe. Separater Abgleich mit den 71 Swift-Warnstellen des PR-01-Unit-Laufs. |

**Fehlgeschlagene Prüfungen** — Keine im abschließenden lokalen Durchlauf. Künstlich ausgelöste Fehler wurden als Negativtests ausgewertet.

**Neue Warnungen** — Die hier ausgeführten Prüfungen ergaben keine neuen Projektwarnungen. Swift-Compiler-, UIKit- und Laufzeitwarnungen von PR 02 sind offen. Der Starter unterscheidet Stellen in geänderten Dateien und Stellen ohne Entsprechung im PR-01-Unit-Lauf. Abweichende Buildumfänge können zusätzliche alte Warnungen sichtbar machen. Der Vergleich betrachtet Fundstellen und unveränderte Quellzeilen. Allgemeine Fehlermarker werden gesondert gruppiert.

## Noch offen auf dem Mac

Auf dem Prüfhost fehlen Apple-SDK und Xcode. Kein nativer Build, kein Simulatorlauf und keine native Freigabe für PR 02. Die Tests messen aufgelöste Farbwerte und an das Label übergebene Rollen. Die tatsächliche Systemdarstellung erfordert eine Sichtprüfung.

1. `PRUEFEN.command` aus PR 02 öffnen. **1 · Unit / Hosting** umfasst 32 Methoden in elf Suites. Die beiden Argumente des Archivtests werden separat auf Vollständigkeit geprüft.
   - DisplaySettingsArchiveTests, DisplaySettingsHydrationTests, TransientDisplaySettingsTests, AppearancePresetRatingModeTests und ContentActivitySourceBindingTests prüfen Speicherung, Isolation und Projektion.
   - AppearanceRootHostingTests und AppearanceActionTests prüfen die gemeinsame Instanz in zwei Fenstern, lokale Overrides, den separat gehosteten Inhalt, Änderungen im offenen Host, Ladebeschriftungen, manuelle Akzente, Rollen und Swipe-Farben.
   - AppearancePaletteTests, AppearanceContrastTests, AppearancePaletteHostingTests und YearInReviewStoryContrastTests bleiben im Lauf.
2. **2 · UI** separat zum gewünschten Zeitpunkt ausführen. Zwei DisplaySettingsRelaunchUITests prüfen Neustart und Testpräferenzen. Drei AppShellRetainedStateUITests prüfen Bibliothek, Profil- und Gruppenwechsel sowie Statistik. Der zusätzliche Fall aus AppShellSettingsTabUITests prüft die Darstellungsnavigation nach Tabwechsel. Alle sechs Fälle verwenden die lokale Shell-Fixture.
3. Je Lauf einen verfügbaren Simulator ab iOS 26 auswählen. Die Sprachreihenfolge bleibt unangetastet. Die Ergebnis-ZIPs liegen je Lauf unter `~/TMC-Simulatortests`. Rohlog und vorhandenes xcresult bleiben lokal.
4. Darstellung mit vier alten Presets, manuelle Änderung und Rücksetzen stichprobenartig prüfen. Für PR 03 zusätzlich die realen Kontrollzustände einschließlich gedrückter, gesperrter und ladender Tasten sowie Swipe, Material, Fotos und Verläufe sichten.

## Commit

`feat(appearance): persist surface style and share appearance across app and test hosts`
