# TMC-THEMES-PR 12/12 · Alle sechs Presets im Zusammenspiel

Stand 22.12.2026 · [Abnahmematrix](TMC_THEMES_PR12_MATRIX.md) · [Praxischeck](TMC_THEMES_PR12_PRAXISCHECK.md) · [Vertrag](../Contracts/APPEARANCE_CONTRACT.md)

**Umsetzung abgeschlossen, native Serienabnahme offen.** Grundlage ist das eingereichte Projekt nach PR 11. Die Swift-Quellen, Verträge und Werkzeuge der Vorlieferung einschließlich der Korrekturen stimmen mit diesem Stand überein. Das persönliche Xcode-Fensterlayout ist vom Delta ausgeschlossen. Die [Entwürfe](TMC_THEMES_DESIGN/TMC-Themes.pdf) und die [Flächenzuordnung](TMC_THEMES_ABDECKUNG.md) bleiben maßgeblich.

## Korrektur im Club

Bei einem festgelegten Abend stand „Festgelegt von“ auf dem Bildschirm vor den Zusagen. Das kombinierte VoiceOver-Ziel nannte die Zusagen zuerst. Auch „Euer Filmvorschlag“ fehlte, weil der sichtbare Informationsblock für VoiceOver verborgen ist. `filmfreaks/ClubHome/ClubHomeNightText.swift` folgt jetzt der Reihenfolge aus `ClubHomeNextMovieNightView` und `ClubHomeMovieNightHeaderView`. Die Daten stammen aus demselben Snapshot. Ein offener Film bleibt ausdrücklich offen. `shell.club.next-night` bleibt ein einziges Ziel.

`filmfreaksTests/ClubHome/ClubHomeThemeTests.swift` prüft die gesamte Ansage für einen begonnenen, ausdrücklich festgelegten Abend mit und ohne Film. Die gesprochene Fokusfolge ist zusätzlich auf dem Gerät zu prüfen.

## Neue Nachweise

- **Gleicher Prozess.** `filmfreaksUITests/ThemeJourneyUITests.swift` und die Erweiterungen `+Settings`, `+ClubAndMovies` und `+Discovery` öffnen die vorhandene AppShell mit lokalen Club-Daten. Die App startet mit Standardflächen. Beide Presets werden in der echten Darstellung gewählt. Der Test prüft Auswahl und Vorschau, Termin und Rückkehr, Filmliste mit Kriterienquelle, Editor ohne Speichern, Backlog, Suche mit Detail, Statistik und den erhaltenen Einstellungspfad. Beim zweiten Durchgang bleibt der Suchtext stehen. Beim Umschalten werden der Refreshzähler sowie die Identität von Stores, Gruppe, Aktivierung, Profil und eigener Bewertungsrevision geprüft.
- **Neustart.** `filmfreaksUITests/DisplaySettingsRelaunchUITests+Presets.swift`, `+Series.swift` und `+Checks.swift` kombinieren `-shell-ui-display-persistence` mit einer je Methode eindeutigen, über den Neustart konstanten `TMC_APP_SHELL_UI_SESSION_ID`. Nach `terminate()` und `.notRunning` prüft der Test die aufgelöste Palette vor der ersten Bedienung. Kein erneutes Setzen des Presets. Drive-In läuft auch mit größter Schrift, erhöhtem Kontrast, reduzierter Bewegung und Transparenz. Zusätzlich werden „Individuell“, veraltetes Jahr im Defaults-Spiegel, Fazit, Rückkehr zur exakten Konfiguration, alle vier bisherigen Designs und Reset geprüft.
- **Speicherung.** `filmfreaksTests/Settings/Appearance/ThemeArchiveJourneyTests.swift` öffnet eine isolierte Ablage zunächst mit alten Defaults ohne Flächenstil. Geprüft werden alle sechs Profile, Dateivorrang, unabhängige Werte, alle 18 Optionen im Archiv der Version 1 und ein erneutes Öffnen ohne Umschreiben. Der getrennte Schlüssel `ContentView_ViewStyle` bleibt unverändert.
- **Zwei Fenster.** `ThemeWindowTests.swift` und `ThemeWindowPages.swift` im selben Ordner montieren einen Bewertungseditor mit Entwurf bei 320 × 720 pt und das Einstellungsziel für eine vorbereitete CSV-Vorschau mit 20 Bewertungen bei 1.024 × 768 pt. Eine gemeinsame `DisplaySettings`-Instanz und zwei `AppShellState`-Instanzen erhalten den reinen Wechsel von Red Carpet zu Drive-In und zurück. Die Tests prüfen unter anderem unterschiedliche Farbschemata, Pfade, Split-Auswahl, fehlende zusätzliche Schreibvorgänge und den Widerruf nur beim tatsächlichen Verlassen des zuständigen Exportziels. Die Hosts teilen eine Testszene. Der echte iPad-Mehrfensterbetrieb bleibt offen.
- **Beobachtung.** Unter `filmfreaks/Testing/` aktiviert `AppShellUITestStage.swift` die vorhandene Palettenprobe für den Persistenzlauf. `AppShellUITestClubPresentation.swift` verwendet dort bei angeforderten Bedienungshilfen `accessibility5`. `AppShellUITestStatusView.swift` liest im passenden lokalen Simulatorfall die Revision des bearbeiteten Films. Der bisherige Zähler bezieht sich auf einen anderen, unbewerteten Film.

Die übrigen Prüfungen zu Entwurfsfortsetzung, Scrollankern, Anbieterwechsel als Gegenprobe, Bildausfall, Filmabendabschluss, Filmjahr, Datenisolation und Export stehen in der [Matrix](TMC_THEMES_PR12_MATRIX.md). Die UI-Auswahl konzentriert sich auf die Serie. Frühere vertagte UI-Läufe bleiben als solche vermerkt.

## Grenzen des Deltas

Der einzige produktive Swift-Eingriff betrifft die Club-Ansage. Quellvergleich und Prüfung der Einbindungen ergaben keine neuen fachlichen Requests, App-Startpfade, globalen `UIAppearance`-Schalter oder Datenformate. Keine Änderung an Bild-, Such- oder Ranking-Schlüsseln, CloudKit, Modellen oder Produktivdaten. Die Testszene bleibt lokal. Nur die Neustartfälle beenden und starten die App absichtlich erneut. Keine neuen Testressourcen in Targets. Scheme, Testplan, Xcode-Projekt, Messwerkzeuge und PDF sind unverändert. Die Laufzeitaussagen müssen die nativen Tests bestätigen.

## Prüfstand

| Bereich | Ergebnis vor Auslieferung |
|---|---|
| Quellstand | 15 Swift-Dateien im Delta. Grammatikvergleich ohne neue Fehler, einheitliche Import-Sichtbarkeit in allen drei Targets. Keine Swift-Typprüfung in dieser Umgebung. |
| Auswahl | 3.380 Methoden in 829 Suiten einschließlich XCTest, 4.171 geplante Ausführungen. 26 eindeutige UI-Kennungen, davon 22 für iPhone und 24 für iPad. Deklarationen und Syntaxbäume abgeglichen. |
| Vorhandene Python-Tests | 98 bestanden. 48 für TMCSimulator, 15 für TMCRecommendations, 21 für TMCYearInReview und 14 für TMCPerformance. |
| Prüfstarter | 33 simulierte Szenarien bestanden. Enthalten sind beide Builds, beide Gerätefamilien, geänderte Auswahl, unvollständige Bäume, Wiederholungen, übersprungene Tests, falsches Ziel und Xcode-Fehler. Warnvergleich separat geprüft. |
| Installation | Vorprüfung, Sicherung und Wiederholung auf Wegwerfkopien, lokale Konflikte vor und nach Installation, verlinkte Pfade, beschädigte Lieferung und Rücknahme bei simuliertem Schreibfehler geprüft. |
| Fehlgeschlagen | Keine der abgeschlossenen lokalen Endprüfungen. Bewusst ausgelöste Fehler wurden als Fehler erkannt. |
| Offen | Swift-Kompilierung, Debug und Release, vollständiger Unit-Lauf mit Hosting und Farbmessung, beide UI-Läufe, echte Aufnahmen, Sprachausgabe, Materialien und Mehrfensterbetrieb. Hier fehlen Apple-SDK und Xcode. |

### Warnungen getrennt bewerten

Der eingereichte Unit-Lauf zu PR 11 bestand auf iPhone 17 Pro mit iOS 26.5 alle 331 Methoden in 89 Suiten, mit Varianten 488 Ausführungen. Keine übersprungenen oder fehlgeschlagenen Fälle. Die 94 Swift-Warnstellen waren bekannt. Eine Stelle in `MovieFeedbackCleanupStatus.swift` hatte sich lediglich verschoben. Keine gemeldeten Laufzeitwarnungen oder unausgeglichenen UIKit-Übergänge. Die 49 weiteren Fehlermarkierungen passen zahlenmäßig zu den absichtlich verweigerten Exportabrufen in neun Tests. Ihr Wortlaut ist ohne Rohprotokoll offen.

**Neue Swift-, Build- und Laufzeitwarnungen in PR 12 sind noch nicht messbar.** Der Starter vergleicht Quellstellen mit PR 11, 10, 09 und 05, weist betroffene Lieferdateien getrennt aus und markiert unklare Meldungen. Bei der vollständigen Auswahl kann eine bisher unbeobachtete Stelle auch aus einem früher nicht gebauten Bereich stammen. Vor der Einstufung die konkrete Quelle und das lokale Protokoll prüfen.

## Installation und Nachweis auf dem Mac

Das Lieferpaket außerhalb der Targets entpacken und zusammenlassen. `INSTALLIEREN.command` prüft den gewählten Ordner mit `filmfreaks.xcodeproj`, sichert ersetzte Originale neben dem Projekt und lehnt lokale Abweichungen ab. Neue Dateien gelangen über die synchronisierten Gruppen ins Projekt.

`PRUEFEN.command` zunächst mit Wahl 1 ausführen. `TMC-Themes-PR12-unit-Ergebnis.zip` auswerten. Anschließend die separaten Builds 4 und 5 und zu gegebener Zeit die UI-Läufe 2 und 3 durchführen. Verfügbare Simulatoren sind über `--list` einsehbar. Das Scheme heißt `filmfreaks`. Tests laufen seriell mit `TMC-Deutsch`. Die Sprachreihenfolge bleibt unverändert. Die UI erwartet deutsche Beschriftungen.

Der Starter legt pro Lauf unter `~/TMC-Simulatortests` einen eigenen Ordner an. Das Ergebnis-ZIP enthält `Ergebnis.json`. Das Rohprotokoll und `Tests.xcresult` mit den Vergleichsaufnahmen verbleiben auf dem Mac. Für die Sichtprüfung zusätzlich den [Praxischeck](TMC_THEMES_PR12_PRAXISCHECK.md) abarbeiten.

## Commit

`test(appearance): verify all six presets across relaunch, navigation and accessibility`
