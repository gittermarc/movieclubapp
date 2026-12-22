# TMC-Themes · Abdeckung der App-Flächen

Stand 22.12.2026 · [Flächeninventar PR 11](TMC_THEMES_PR11.md) · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Abnahme PR 12](TMC_THEMES_PR12_MATRIX.md)

PR 12 berichtigt die Lesereihenfolge am kombinierten Club-Ziel. Die Flächenzuordnung bleibt gleich. Der [Praxischeck](TMC_THEMES_PR12_PRAXISCHECK.md) enthält den Vergleich mit allen drei Entwurfsseiten.

Diese Übersicht ordnet die Farbentscheidungen ihren sichtbaren Aufrufern zu. Sie beschreibt die Quellprüfung. Die Sichtprüfung mit Fotos, Material, Verläufen, großer Schrift und nativen Dialogen folgt separat.

## Wege durch die App

| Bereich | Sichtbarer Weg und Verantwortung |
|---|---|
| 01 · Palette | `AppearanceSwatches`, `AppearancePalette` und `AppearancePaletteReader` liefern Rollen aus Flächenstil, wirksamem Schema und Zugänglichkeitswerten. Ein individuelles Preset bleibt möglich. |
| 02 · Wurzeln und Tasten | `FilmfreaksLiveAppRoot`, montierte Test-Shell und Entwurfshost teilen `movieClubAppearance`. Der native Primärstil bleibt der Rückfall für bisherige Systemprofile. |
| 03 · Darstellung | `SettingsDestinationView` führt zu `AppearanceSettingsView`. Die sechs Presetkarten zeigen jeweils das eigene Schema nur innerhalb der Karte. Transparente Listenzeilen lassen Karte und Vorschau selbst zeichnen. |
| 04 · Club und Navigation | `AppShellView`, `AppShellContextInset`, Kontextzeile und Club-Dashboard nutzen die Kopf- und Kartenrollen. Clubaktivitäten öffnen `GroupActivityListView` mit `UnifiedGroupActivityRowView`. |
| 05 · Filme | `AppMoviesSplitView` und `MovieLibraryView` sowie der weitere `ContentView` verwenden die gemeinsame Bibliotheksdarstellung. Listen, Kompaktzeilen und Raster behalten ihre Auswahl. Das Bewertungssymbol aus PR 10 bleibt erhalten. |
| 06 · Filmabend | `MovieNightPage` und `MovieNightSurface` gestalten Planung, Kalender, Roulette und Abstimmungen. Auch Erinnerungshilfe und Karussell haben eigene Palettenzweige. |
| 07 · Entdecken | `AppShellDiscoverView` und `MovieSearchSheetView` führen zur selben Suche. Kopf, Regale, Kandidaten, Toast und Feedback nutzen die Suchdarstellung. |
| 08 · Details | Film, Suchdetail und Person verwenden `MovieDetailTheme`. Fehlt ein Ziel in Sammlung, Suche, Aktivität oder Timeline, greift die gemeinsame `AppUnavailableNotice`. |
| 09 · Bewertungen | Bewertungsbogen, Rezensionen und Speicherleiste verwenden eigene Karten- und Aktionsrollen. Der Farbverlauf am Regler hat eine fachliche Bedeutung. |
| 10 · Statistik | `StatsTheme`, Ziele, Timeline und die Bedienelemente des Filmjahrs folgen der Palette. Filmjahr-Story und gerenderte Karte behalten ihre Bildsprache. |
| 11 · Einstellungen | Der Tab und das bisherige `SettingsSheetView` nutzen `SettingsView`. `SettingsAppearanceBoundary` löst bei einem einzeln gehosteten Ziel die vorhandene Darstellung auf. `settingsSurface` setzt den Scrollgrund, `settingsRow` die Zeilen und Separatoren. Das gilt auch für Suche, Speicherfehler, ausgeblendete Filme, Streaming, Sync, Wiederherstellung, Cache, Info und Hilfen. |
| 11 · Gruppen und Profile | Gruppenübersicht, Status, aktive Karte und Mitglieder verwenden `GroupCardColors`, `MemberSelectionRow` und die bestehenden Avatarrollen. Die eigene Teilnehmeransicht und der Avatarzuschnitt übernehmen den Stil. Text, Haken, Initialen und Zugänglichkeitsmerkmale ergänzen die Farbe. |
| 11 · Export | Nur der Fensterweg öffnet `CollectionExportDestination`. Die eigene Lesespalte, Hinweise, Vorschau, Bestätigung und Aktionen liegen im Stilbereich. Der Gruppenname im Export bleibt sichtbar. Ein zusätzlicher allgemeiner Kontextkopf entfällt. |
| 11 · Nebenflächen | QuickStart nutzt native Seiten und Höhenmessung. `ToastHost` zeigt `AppToastBanner`, die Einstellungen behalten ihre lokale Rückmeldung. Aktivitäts-Sheet, Leerzustände und das separat hostbare `AddMovieView` erben die Darstellung. |

## Quellprüfung

Verglichen wurden alle Swift-Dateien unter `filmfreaks` im Anhang und im Lieferstand, einschließlich `Testing`. Eine Zeile zählt je Kategorie höchstens einmal. Reine Kommentarzeilen sind ausgenommen. Die Spalten zu Dateien und Zeilen zählen statische Treffer, auch Eingabewerte und bedingte Rückfälle. Zur Einordnung wurden die einschlägigen Zweige und deren Aufrufer geprüft.

| Suchfamilie | Zeilen vorher | Zeilen jetzt | Dateien jetzt | Davon außerhalb von Testing |
|---|---:|---:|---:|---:|
| Systemhintergründe und Systemfüllungen einschließlich Gruppierung | 75 | 72 | 55 | 55 |
| Materialtypen und Materialstärken | 29 | 29 | 25 | 24 |
| `.bar` als Stil oder Rolle, ohne Symbolnamen wie `chart.bar` | 19 | 19 | 13 | 3 |
| `.accentColor` und Text mit `.tint` | 44 | 43 | 36 | 34 |
| Benannte feste Farben in `foregroundStyle`, `foregroundColor` und `tint` einschließlich Rückfällen auf derselben Zeile | 42 | 43 | 20 | 20 |
| Gradienten und `.gradient` | 21 | 21 | 15 | 15 |
| `.borderedProminent` | 1 | 1 | 1 | 1 |
| `.listRowBackground` | 30 | 30 | 13 | 13 |
| Schemawunsch, lokales Farbschema und Leisten-Schema | 7 | 7 | 7 | 7 |

Ausgangsstand 1.546 Swift-Dateien, Lieferstand 1.553. Zusätzlich geprüft wurden die Verwendung von `List` und `Form`, freie Hinweise, eigene Fehleransichten, Selektionsfüllungen und die jeweiligen Aufrufer. Eine Stelle im Quelltext kann zahlreiche Zeilen gestalten. Beispielsweise tragen Anbieter und Länder über `settingsRow` dieselbe Zeilenregel.

## Warum Stellen verbleiben

- **Systemfarben und Material** bleiben für `standard` und eigenständig gehostete Ansichten ohne Palette verfügbar. In den beiden Kinostilen haben opake Flächen Vorrang. Die obere Clubzeile, die Speicherleiste für Bewertungen und `MovieNightSurface` behandeln `.bar` jeweils lokal. Die weiteren Treffer für `.bar` gehören zu Testbedienfeldern.
- **Akzente** kommen häufig über den geerbten Tint, etwa an den Haken der Regionsauswahl. Der blaue Aktiv-Hintergrund bei Mitgliedern ist auf den bisherigen Systemzweig begrenzt. Die aktive Auswahl im Kinostil zeigt Text und Haken. Farben der sechs Mustervorschauen sind absichtlich unabhängig von der Umgebung.
- **Signale** wie rote Fehlersymbole, orange Hinweise, grüne Erledigungszeichen, destruktive Rollen, Bewertungsskalen und Diagramme behalten ihre Bedeutung. Fließtext verwendet auf Kinoflächen lesbare Textrollen. Die verbleibende native prominente Taste liegt im gemeinsamen Aktionsstil. Die Exportaktion besitzt ihren eigenen Größen- und Kontrastvertrag.
- **Bilder** wie Plakate, Anbieterlogos, Avatare und das TMDB-Logo bleiben unverändert. Masken am Roulette, die Abdunklung von Bildern und der weiße Zuschnittring sind Bildhilfen. Die aktive Gruppenkarte deckt das Schmuckbild in den Kinostilen zu mindestens 90 Prozent ab. Bei höherem Kontrast oder reduzierter Transparenz entfällt diese Dekoration.
- **Start und Filmjahr** behalten ihr eigenes Motiv. Der Splash folgt dem [Qualitätsvertrag](../Contracts/QUALITY_CONTRACT.md). Die dunkle Story-Leiste und kunstbezogene Verläufe gehören zum [Filmjahr](../Contracts/YEAR_IN_REVIEW_CONTRACT.md). Die App fordert ihr Schema weiterhin nur am gemeinsamen Wurzelmodifier an. Andere Leisten übernehmen das lokal wirksame Schema.
- **Systemoberflächen** behalten die native Darstellung. Dazu zählen Tastatur, Suchfeld-Innenleben, Menüs, Warn- und Bestätigungsdialoge, Fotoauswahl, Kamera, Browser, iCloud-Freigabe, Dateiablage und Teilen. Die App gestaltet die Auslöser und eigene Rückmeldungen. Es gibt keine globale UIKit-Umschaltung.
- **Aufrufer ohne Live-Einstieg** wurden gesondert behandelt. Für `GroupActivityTeaserView`, `ContextBarTitleView` und `MovieMetadataKeywordSectionView` fand sich kein produktiver Aufruf. `AddMovieView` bleibt separat hostbar. Für diese Ansichten wird kein zusätzlicher Navigationsweg eingerichtet.

## Sichtprüfung für die Abnahme

Beide Kinostile und ein bisheriges Preset an identischen lokalen Daten vergleichen. Auf schmalem iPhone sowie im breiten und verengten iPad-Fenster Lesbarkeit und Touchziele kontrollieren. Danach hohen Kontrast, reduzierte Transparenz, reduzierte Bewegung und große Schrift prüfen. Besonders relevant sind das Gruppenbild unter langem Text, helle und dunkle Originalfotos, Wechsel bei offener Exportvorschau, Rückkehr aus nativen Dialogen und VoiceOver. Die bisherige [Designreferenz](TMC_THEMES_DESIGN/TMC-Themes.pdf) bleibt unverändert.
