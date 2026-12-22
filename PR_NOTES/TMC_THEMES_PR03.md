# TMC-THEMES · PR 03/12 · Presets und Live-Vorschau

22.12.2026 · filmfreaks · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Entwurf, Seite 3](TMC_THEMES_DESIGN/TMC-Themes.pdf) · [PR 02](TMC_THEMES_PR02.md)

## Bedienung

Einstellungen → Darstellung zeigt Blockbuster, Film Noir, Festival Cut, Neon Night, Red Carpet und Drive-In. Die aktive Karte wird beim Öffnen eingeblendet. Das horizontale Verschieben ändert keine Einstellung. Antippen übernimmt das Profil in einem Batch.

| Profil | Schema, Schrift und Akzent | Dichte, Ecken, Liste und Raster | Bewertung |
|---|---|---|---|
| Red Carpet | Dunkel, Serif, Champagner | Cozy, Rund, Cards, groß | Stern und Zahl |
| Drive-In | Hell, Rounded, Kobalt | Normal, Extra, Plain, normal | Ø und Zahl |

Bei beiden sind Bewertungen, TMDb als Ersatzwert, Jahr, Sichtungsdatum und Kompaktposter eingeschaltet. Ort und Vorschlagender sind zunächst aus. Die Schalter bleiben verfügbar. Die Presetwahl lässt `ratingDisplayMode`, `showGroupActivityCard` und `ContentView_ViewStyle` unangetastet.

Eine abweichende Listenform, Schrift, Farbe oder Schemawahl führt zu „Individuell“. Der gespeicherte Flächenstil bleibt dabei aktiv. Sobald alle Profilwerte wieder stimmen, wird das Preset erkannt. Jedes ältere Preset und der ausdrückliche Reset setzen die Fläche auf `standard`. Reset stellt auch die bisherigen Standardwerte der Darstellung wieder her.

## Technische Grenzen

- `redCarpet` und `driveIn` folgen auf `neonNight`. Die bisherigen Kennungen und Konfigurationen bleiben erhalten. Akzente und Flächenstil werden mit dem vorhandenen v1-Archiv und dem bisherigen Defaults-Weg gespeichert. Der exakte Vergleich ist nur eine Anzeigehilfe.
- `champagne` und `cobalt` lesen die vorhandenen hellen und dunklen Tabellen. Passende Paare verwenden die Originalwerte, auch nach einem Wechsel zurück zum Entwurfsschema. Auf der jeweils anderen Themenfläche gilt die manuelle Kontrastkorrektur. Auf Systemflächen erhalten die beiden neuen Akzente eine geeignete Beschriftung. Gelb, Blau und die übrigen bisherigen Optionen behalten ihre Bedeutung.
- Jede Auswahlkarte liest ihr eigenes Profil. Das lokale Schema bleibt innerhalb des Labels. Schrift, Motiv, drei Tags, innere Kontur und Haken sind unabhängig vom aktiven Profil. Die äußere Kontur verwendet die Umgebung. Die Kennungen folgen `appearance.preset.<rawValue>` und `appearance.accent.<rawValue>`. VoiceOver erhält die Auswahl zusätzlich als Zustand. Bei Platzmangel stehen die Tags untereinander. Reduzierte Bewegung deaktiviert Zoom und beide snappy-Animationen.
- Die Filmvorschau verwendet das beobachtete Objekt, echte Abstände und `RatingBadgeView`. Die erste Beispielzeile wechselt mit dem Durchschnitt, die kompakte zweite hat keine Gruppenwertung. Dort erscheint bei aktivierter Option TMDb. Die Ansicht benötigt weder Store noch Bild- oder Metadatenabruf. Bei sehr großer Schrift wechseln segmentierte Auswahlen zu Menüs.
- Die Gestaltung der übrigen App-Bereiche folgt ab PR 04. Keine Änderungen an Fachmodellen, CloudKit, Xcode-Projekt, Scheme, Testplan oder Messwerkzeugen. Die PDF bleibt unverändert außerhalb der Targets.

## PR 02 FIX01 und Warnungen

Der eingereichte PR-02-Lauf bestand 32 von 32 Methoden. Die zusätzliche Warnstelle zur Abfrage von `Thread.isMainThread` lag im asynchronen Testcode von `ContentActivitySourceBindingTests`. Die identische Korrektur aus FIX01 ist enthalten. Die Messung erfolgt synchron im Zähler direkt beim Aufruf. Der Prüfstarter vergleicht mit 99 früheren Swift-Warnstellen und weist Fundstellen in gelieferten Dateien gesondert aus. Änderungen an einer Quellzeile müssen erneut bewertet werden. Eine fehlende Meldung in einem inkrementellen Build belegt keine vollständige Warnungsfreiheit.

## Prüfstand

| Prüfung | Stand |
|---|---|
| Lokaler Swift-Syntaxvergleich | 33 geänderte oder neue Swift-Dateien ohne zusätzliche Parserfehler. Keine Typprüfung mit dem Apple-SDK. |
| Unabhängige sRGB-Rechnung | Vier Farbsätze, 39.304 Kombinationen der manuellen Kontrastkorrektur, lesbare Primärpaare mit 13,49 und 8,27 zu 1. |
| Python-Projekttests | 98 bestanden, davon 48 Simulator, 14 Performance, 15 Empfehlungen und 21 Filmjahr. |
| Prüfstarter | 26 simulierte Szenarien mit echten Projektkennungen bestanden. Einschließlich unvollständiger Ergebnisse, falscher Geräte, Buildfehler, Warnungsvergleich und Sprachbeobachtung. |
| Installation auf Wegwerfkopien | Vorprüfung, Sicherung, Dateivergleich, wiederholte Installation, Konflikte, Pfadschutz und Rücknahme bei simuliertem Schreibfehler geprüft. |
| Fehlgeschlagen | Keine der abschließend ausgeführten lokalen Prüfungen. |
| Neue Xcode-Warnungen | Offen. Auf dem ausführenden System fehlen Xcode und das Apple-SDK. |
| Native Prüfung und Sichtkontrolle | Offen. Die früheren UI-Läufe wurden vertagt. |

## Auf dem Mac

Nach `INSTALLIEREN.command` jeweils `PRUEFEN.command` im entpackten Lieferordner öffnen. Der Starter verwendet das Scheme filmfreaks, Debug, den seriellen Plan TMC-Deutsch und gezielte `-only-testing`-Kennungen. Jeder gestartete Lauf hat einen eigenen Ergebnisordner unter `~/TMC-Simulatortests`. Zum Teilen genügt das jeweilige Ergebnis-ZIP. Die Simulatorsprache bleibt unverändert.

1. **Unit / Hosting** umfasst 43 Methoden in 14 Suites. Die Profiltests prüfen sechs unterschiedliche Konfigurationen und alle 36 Übergänge je Bewertungsmodus. Hinzu kommen Defaults, Archiv mit veraltetem Spiegel, Neustart, Reset, individuelle Änderungen, native Farbauflösung, Kontrast, Layout und Wechsel bei geöffneter Ansicht. Aktivitätsbindung und Filmjahr-Kontrast bleiben enthalten.
2. **UI · iPhone** umfasst zehn Fälle aus `DisplaySettingsRelaunchUITests`, `AppShellSettingsTabUITests` und `AppShellRetainedStateUITests`.
3. **UI · iPad** umfasst neun Fälle. Die Prüfung der unteren iPhone-Tableiste entfällt.

Die beiden neuen Relaunch-Tests verwenden `-shell-ui-display-persistence` und dieselbe isolierte Sitzungskennung über den echten Prozessneustart hinweg. Danach werden `appearance.preset.redCarpet` bzw. `appearance.preset.driveIn` ohne erneutes Anwenden oder horizontales Nachhelfen geprüft. Der zweite Test nutzt zusätzlich `-shell-ui-display-accessible` mit großer Schrift, hohem Kontrast sowie reduzierter Bewegung und Transparenz.

Für die Sichtkontrolle beide Motive mit der dritten PDF-Seite vergleichen. Die sechste Karte auch bei schmalem Fenster prüfen. Alle Karten anwählen, frei zurückscrollen und mit VoiceOver anhören. Champagner und Kobalt auf Systemflächen und jeweils mit der anderen Themenfläche testen. Den Durchschnitt wechseln, TMDb ausblenden, Ort und Vorschlagenden einblenden, Änderungen zurückstellen und anschließend ein älteres Profil sowie Reset prüfen. Echte Betätigung, Materialien, Fotos und Verläufe bleiben gesonderte Sichtprüfungen.

## Commit

`feat(appearance): add Red Carpet and Drive-In presets with adaptive live previews`
