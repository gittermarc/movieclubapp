# TMC-THEMES-PR 09/12 · Bewertungen

22.12.2026 · filmfreaks · [Gestaltung](../Contracts/APPEARANCE_CONTRACT.md) · [Qualität](../Contracts/QUALITY_CONTRACT.md) · [Isolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) · [Fortsetzung](../Contracts/RATING_CONTINUATION_CONTRACT.md) · [Filmabendabschluss](../Contracts/MOVIE_NIGHT_COMPLETION_CONTRACT.md)

## Ausgangspunkt

Die 3.005 Projektdateien im gelieferten Stand stimmen inhaltlich mit PR 08 einschließlich [FIX01](TMC_THEMES_PR08_FIX01.md) überein. Das frühere native Ergebnis von FIX01 meldet 126 bestandene Methoden, keine Auslassung, drei bekannte Swift-Warnstellen und keine unausgeglichenen UIKit-Übergänge. Die [PDF](TMC_THEMES_DESIGN/TMC-Themes.pdf) enthält Referenzen für Club, Filme und Darstellung. Die Bewertungsflächen verwenden die dort festgelegten Paletten und den vorhandenen Aufbau des Editors.

## Umsetzung

- Der Einstieg im Filmkopf und die Backlog-Sperre behalten ihre getrennten Ziele. Der vorhandene ältere Teaser bleibt für seine Vorschau verfügbar. Im Filmkopf entsteht kein zusätzlicher Bewertungseinstieg.
- Die vorhandene Sitzung führt weiter zu `MovieRatingsSheetView` oder zum Zustand für einen nicht mehr verfügbaren Film. Die Präsentation bezieht Schema, Akzent und Schrift aus `MovieDetailAppearance`. Kommentar, Kriterien, Profilmenü, Entwurf, Konflikt, Speicherfeedback und angehaltene Übergabe folgen der wirksamen Palette. Rot für Fehler und destruktive Rollen bleiben erhalten. Texte und Symbole geben den Zustand an.
- Die untere Leiste bleibt als `safeAreaInset` außerhalb des Formulars. Bei wenig Höhe kann sie die Beschriftung der Tasten und den Fortschritt verkürzen. Die zugänglichen Namen bleiben vollständig. Speichern und Fortsetzen bleiben eigene Tasten mit ihren bisherigen Freigaben. In der Gruppenansicht und im Volltext erscheint keine Speicherleiste.
- `MovieRatingCardStyle` verwendet bei expliziter Themenpalette opake Karten und eingelassene Flächen, auch bei reduzierter Transparenz. Standard behält das angeforderte Material beziehungsweise den bisherigen deckenden Ersatz. Die Aufrufer in Gruppeneinstellungen, Timeline und Statistik erhalten weiterhin die bisherige Umrandung. Die folgenden Serienbereiche bleiben offen.
- `MovieRatingScoreStyle` wählt die Schrift auf der tatsächlichen Fazitfüllung. Der Regler erhält eine separat korrigierte Spur. Die fünf Farbstopps des Verlaufs, die zehn Fazitstufen und die drei Stufen je Kriterium bleiben erhalten. Hohle und gefüllte Segmente, Zahl und Text unterscheiden die Zustände. Die Nullposition bedeutet im Editor keine Auswahl. Reine Rezensionen erzeugen keine Zahlen. Weder der Listenstern noch die Badge-Auswahl verändern die Skalen.
- Der vollständige Kommentar bleibt auswählbar. Rezension, Gruppenmittel und persönliches Kriterienprofil behalten Reihenfolge, Autorenzuordnung und VoiceOver-Zusammenfassungen. Der UI-Test prüft den letzten Absatz direkt am Textlabel.

## Erhaltene Grenzen

`MovieRatingFlowSession`, Entwurfsablage, Speicherfreigabe, Profilwechsel, Lebenszyklus, Handoff und Fortsetzungsmodell bleiben fachlich und im Quelltext unverändert. Im Flow-Host erhält allein der nicht verfügbare Zustand den zusätzlichen Darstellungsmodifier. Keine neue Sitzung, kein Austausch über `.id` und keine Darstellung in einem Eingabeschlüssel. Keine Änderung an RatingCalculation, Fachmodellen, Live-Diensten, CloudKit, Projektdatei, Scheme, Testplan oder Messwerkzeugen.

## Neue Tests

| Suite | Abdeckung |
|---|---|
| MovieRatingEditorThemeTests | Drei Methoden. Offenes Sheet in einem separaten Testfenster ohne Tastaturfokus mit bestätigtem Erscheinen, Wechsel der Fläche hin und zurück, Editor-, Profil- und Speicheridentität, sieben Eingaben, Kommentar, aufgeklappte Kriterien, lokale Schreibzähler, schmale Leiste mit 210 pt verfügbarer Höhe und maximaler Schrift. |
| MovieRatingScoreThemeTests | Vier Methoden. Sechs Presets, beide Schemata, beide Kontraststufen und beide Transparenzstufen, alle Fazitfüllungen, neutrale und aktive Kriterienmarkierungen, schmale Regler mit größter Schrift. |
| MovieRatingReviewThemeTests | Drei Methoden. Standardmaterial und deckende Alternative, Karten- und Textkontraste, Gruppenwerte, kurze Wertung und langer reiner Text bei 280 pt. |
| RatingEditorThemeUITests | Zwei lokale Fälle. Red Carpet → Drive-In → Red Carpet mit ausgewähltem Fazit und offener Eingabe, Tippen ohne erneutes Antippen, Schließen und Wiederöffnen. Gruppenrezension bei 320 pt unter Drive-In mit AX5, erhöhtem Kontrast und reduzierter Transparenz. |

Der Testschalter `-rating-ui-editor-theme` wirkt nur in der isolierten Debug-Fixture des Simulators. Die Probe wartet auf die regulär geschriebene lokale Entwurfsrevision. Sie liest diese zurück und vergleicht Instanzen, Kontext, Mitglied, Eingabe, Save-Token, Bibliotheksrevision sowie Entwurfs- und Cache-Schreibversuche. Sie löst keine Sicherung aus. Nach außen gelangen nur Prüfstatus und Zähler. Die Bewertung bleibt bis zur ausdrücklichen Abgabe ungesendet. Die bisherigen Tests zu Neustart, Profilwechsel, Speicherfehler, Konflikt, Filmabendübergabe und Fortsetzung sind in der Auswahl enthalten.

## Prüfstand

**Hier ausgeführt und bestanden**

- 42 neue oder geänderte Swift-Dateien mit dem Swift-Grammatikparser und auf einheitliche Imports geprüft. Alle 35 vorhandenen Accessibility-Kennungen in den betroffenen produktiven Dateien sowie die Aufgaben, Wechselbeobachter, Sperrbedingungen und Navigationsziele im Quellvergleich erhalten.
- Unabhängige sRGB-Rechnung für die vier Palettenvarianten. Minimum 6,12 zu 1 für 60 Kombinationen aus Schrift und Hintergrund, 3,18 zu 1 für 20 über ihren Hintergründen verrechnete Trennlinien. Schwarz oder Weiß über den zehn Fazitfarben erreicht rechnerisch mindestens 4,88 zu 1. Diese Rechnung ersetzt keine Messung der durch SwiftUI aufgelösten Farben.
- 98 vorhandene Python-Tests der vier Projektwerkzeuge bestanden. Getrennter Abgleich der Swift-Testdeklarationen, 29 simulierte Fälle des Prüfstarters einschließlich Ausfällen, Auslassungen, Geräteauswahl und Ergebnisformat sowie Warnvergleich mit den Ergebnisdateien aus PR 07, PR 08 und FIX01.
- Paketprüfung auf Wegwerfkopien mit Probelauf, Übernahme, byteweisem Abgleich, Sicherung, Wiederholung, Konflikten vor und nach Installation, unsicheren Pfaden, beschädigter Lieferung und Rücknahme bei simuliertem Schreibfehler.

**Fehlgeschlagen**

Kein verbleibender Fehler in den hier ausführbaren Prüfungen. Die absichtlich ausgelösten Fehlerfälle mussten jeweils erkannt werden.

**Neue Warnungen**

Keine Warnung aus den lokalen Abschlussprüfungen. Swift-, UIKit- und Laufzeitmeldungen des neuen Stands sind erst nach einem nativen Lauf bewertbar. Der Starter trennt Warnstellen im Patch von anderen Fundstellen. Er vergleicht mit den drei früheren Unit-Ergebnissen und wertet nur eine belegte, unveränderte Quellzeile als bekannt.

**Offen auf dem Mac**

Apple-SDK, Swift-Typprüfung, Debug-Build und Simulatorläufe stehen aus. Die native Abnahme umfasst die tatsächlichen Kontraste, Tastatur mit und ohne Hardwaretastatur, reale Fokusfolge mit VoiceOver, Schließen bei ausstehendem Konflikt, reduzierte Bewegung, Material, Verläufe und die Lesbarkeit der kompakten Speicherleiste. Die UI-Läufe aus früheren PRs bleiben vertagt.

## Installation und Reihenfolge

1. Lieferordner außerhalb der Targets entpacken. `INSTALLIEREN.command` starten und gegebenenfalls den Ordner mit `filmfreaks.xcodeproj` auswählen. Der Installer prüft alle Ziele vorab, sichert ersetzte Originale neben dem Projekt und überspringt identische Dateien.
2. `PRUEFEN.command` aus demselben Paket starten. Zuerst Wahl 1 auf dem iPhone. 47 Suiten mit 214 Methoden ergeben mit Parametrisierungen 232 geplante Ausführungen. `TMC-Themes-PR09-unit-Ergebnis.zip` auf fehlende Fälle und Warnstellen prüfen.
3. Später Wahl 2 auf dem iPhone und Wahl 3 auf dem iPad im Vollbild mit je 41 UI-Methoden. Vorhandene Simulatoren, serieller Plan `TMC-Deutsch` und explizite `-only-testing`-Kennungen. Der Starter ändert die Sprache nicht.
4. Jeder gestartete Lauf erhält einen eigenen Ordner unter `~/TMC-Simulatortests`. Die kompakte Auswertung liegt im Ergebnis-ZIP. Buildprotokoll und das von Xcode erzeugte Ergebnisbündel bleiben lokal.

## Commit

`feat(ratings): theme rating editors and review surfaces while preserving score semantics`
