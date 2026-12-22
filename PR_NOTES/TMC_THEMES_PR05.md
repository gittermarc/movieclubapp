# TMC-THEMES · PR 05/12 · Filme und Backlog

Stand 22.12.2026 · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Entwurf „Filme“, Seite 2](TMC_THEMES_DESIGN/TMC-Themes.pdf) · [PR 04](TMC_THEMES_PR04.md)

## Ausgangspunkt und Umfang

Die Swift-Prüfsumme des eingereichten Projekts stimmt mit dem bestandenen PR-04-Unit-Lauf überein. Alle 71 damals gelieferten Dateien sind enthalten, einschließlich des korrigierten Vorschautests aus PR 03 FIX02. Die Design-PDF bleibt unverändert außerhalb der Targets.

- `AppMoviesSplitView` reicht die ID des sichtbaren, bereits geprüften Detailziels an die breite Sammlung weiter. Die aktive Zeile oder Zelle zeigt eine kräftige Kontur, einen Haken und das ausgewählte VoiceOver-Merkmal. Navigation, Zurückweg, Detailhost und Aktivierungsprüfung bleiben im Split.
- `MovieLibraryView` und der weitere Host `ContentView` verwenden die vorhandene Darstellung. Kopf, Ergebniszähler, Filter, Sortierung, Ansichtsmenü, Suchfeld, Status und Leerzustände beziehen ihre Farben aus der Umgebung. Die Segmentfarben sind lokal an eine Instanz des nativen Steuerelements gebunden. Bei zu großer Schrift stehen die beiden Alternativen untereinander. Die Einstellung wirkt auf keine anderen Systemelemente.
- `ContentMainAreaView` hält das Suchfeld auch bei null Treffern im bisherigen Scrollbereich. Die beiden Suchtexte, Scrollanker, die Backlog-Wartephase und die bisherigen Sortierbindungen bleiben getrennt. Das Datenmodell und der Aktualisierungsweg bleiben unverändert.
- `ContentMovieSurface` zeichnet die Karte am Filmlink. Ein eigener Listenhintergrund verhindert zusätzliche Systemkarten. Red Carpet nutzt Bordeaux, eine feine goldene Linie und die Cozy-Abstände. Drive-In zeigt Zeilen direkt auf Creme, eine einzelne Trennlinie und kobaltblaue Aktionen. Die manuelle Kartenwahl bleibt unabhängig von `ContentView_ViewStyle`.
- `ContentMovieActionLayout` ordnet die vorhandenen zwei Ziele nebeneinander oder bei wenig Platz untereinander an. Der normale und der kompakte Posterplatz bleiben bei 50 × 75 bzw. 34 × 50 pt. Im Raster bestimmt `posterGridMetrics` die Mindestbreite. Die Postergröße wird im reservierten 2:3-Platz gemessen. Die Palette ist kein Bildschlüssel.
- `ContentMovieCaption` verbindet Titel, sichtbare Metadaten, persönlichen Status und optionalen Zahlenwert. Für die neuen Flächen gelten die Metadatenschalter auch in der kompakten und der Rasteransicht. Die vier bisherigen Profile behalten den bisherigen Informationsumfang. Fehlende Sichtungsdaten liefern kein Ersatzdatum.
- `ContentRatingValueView` verwendet `RatingBadgeView` und die vorhandene Quellenentscheidung. Die Quelle kann unter die Zahl wechseln. Kriterien, Fazit, Kriterien-Fallback und TMDb bleiben unterscheidbar. Ein Textbeitrag ergibt keine erfundene Zahl. Die eigene Beitragsanzeige bleibt unabhängig. Die Listentaste, der führende Swipe ohne vollständiges Durchwischen sowie Kontextmenü und VoiceOver-Aktion am Raster führen zum vorhandenen Editor.
- Die Clubsortierung behält den vorhandenen Mitglieder- und Datenbezug. Kopf und aufklappbare Gründe einschließlich „Warum?“ verwenden die aktuelle Palette. Weder der Flächenstil noch der gewählte Akzent gehen in Ranking, Suche oder die Eingabesignaturen ein. Bewertungsmodus, die Sichtbarkeit des TMDb-Ersatzwertes und echte Datenwechsel können weiterhin einen neuen Aufbau auslösen.

Unverändert bleiben Modelle, Datenablagen, CloudKit, Live-Dienste, Scheme, Targets, Testplan und Messwerkzeuge. Die fachliche Detailansicht und der Bewertungseditor folgen in späteren PRs. Für die fachlichen Grenzen gelten [Sichtungsdatum](../Contracts/WATCHED_DATE_CONTRACT.md), [Bewertungsfortsetzung](../Contracts/RATING_CONTINUATION_CONTRACT.md), [Empfehlungen](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md), [Qualität](../Contracts/QUALITY_CONTRACT.md) und [Testisolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md).

## Prüfstand

| Status | Bereich | Ergebnis |
|---|---|---|
| Ausgeführt | Quellvergleich und Struktur | 46 Swift-Dateien, keine zusätzlichen Syntaxbefunde im verwendeten Parser. Einheitliche Importzugriffe je Target. Bestehende Projekt- und Werkzeugdateien unverändert. |
| Ausgeführt | Unabhängige sRGB-Nachrechnung | Vier Farbschemavarianten mit 39.304 Kombinationen für individuelle Akzente einschließlich des weißen Swipe-Labels. Primärpaare rund 13,49 zu 1 und 8,27 zu 1. |
| Ausgeführt | Python-Tests der Projektwerkzeuge | 48 Simulator-, 14 Performance-, 15 Empfehlungs- und 21 Filmjahrtests bestanden. |
| Ausgeführt | Prüfstarter mit simulierten Xcode-Antworten | 28 Abläufe mit dem Testinventar des Projekts. Darunter unvollständige Varianten, falsches Ziel, fehlendes Ergebnisbündel und Abbruch. |
| Ausgeführt | Installer und fertiges ZIP | Vorprüfung, Sicherung, Dateivergleich, wiederholte Installation und lokale Konflikte auf Wegwerfkopien geprüft. Zusätzlich Pfadschutz, defekter Lieferinhalt und Rücknahme nach simuliertem Schreibfehler geprüft. |
| Fehlgeschlagen | Lokale Abschlussprüfungen | Keine verbleibenden Fehler. Die absichtlich ausgelösten Fehlerfälle wurden erkannt. |
| Offen | Native Freigabe | Ohne Apple-SDK bleiben Xcode-Build, Swift-Typprüfung, Unit- und UI-Läufe, VoiceOver und Sichtprüfung offen. |

### Warnungen

Beim Unit-Lauf aus PR 04 bestanden 74/74 Methoden. Es gab 86 bekannte Swift-Warnstellen und keine neue Warnstelle. Die zuvor 16 UIKit-Meldungen traten dort nicht mehr auf. Vier weitere Logmarker waren ohne vollständiges Protokoll nicht zuzuordnen.

Neue Swift-Warnungen aus PR 05 lassen sich erst nach dem nativen Build beurteilen. `patchWarnings` kennzeichnet betroffene Lieferdateien. `warningSitesOutsideUnitPR04` und `warningSitesOutsideBothBaselines` vergleichen mit den bekannten Stellen aus PR 04 und zusätzlich PR 03 FIX01. `logMarkers.sourceErrorLabels` zählt nur exakt im lokalen Quelltext wiedergefundene Argumente wie `error: error` im Umfeld einer Swift-Diagnose separat. Echte Diagnosen und ungeklärte Logmarker bleiben sichtbar. Die alten vier Marker werden dadurch nicht rückwirkend erklärt.

## Testreihenfolge auf dem Mac

Nach `INSTALLIEREN.command` jeweils `PRUEFEN.command` aus demselben Paket öffnen. Der Starter prüft das installierte Projekt, verwendet explizite `-only-testing`-Kennungen mit dem seriellen Plan `TMC-Deutsch` in Debug und ändert die Sprache nicht.

1. **Unit / Hosting** umfasst 111 Methoden in 21 Suites. Dazu gehören die 13 neuen Methoden aus `ContentLibraryThemeTests`, `ContentLibraryThemeHostingTests` und `ContentLibraryControlsHostingTests`. Die Auswahl enthält unter anderem `ContentRatingValuePresentationTests`, `ContentMovieRatingFallbackTests`, `ContentMovieItemsModelTests`, `PosterConsumerSizingTests` und `RecommendationLayoutTests`. Zehn parametrisierte Methoden werden zusätzlich auf ihre insgesamt 36 Argumentvarianten geprüft.
2. **UI iPhone** umfasst 22 Fälle. Vier neue Tests vergleichen beide Sammlungen, Ansichtswechsel, Suche ohne Treffer, direkte Bewertung, Wischaktion, Filter und Sortierung, Rückkehr aus dem Detail, lange Titel, einen Textbeitrag ohne Zahl und leeren Backlog.
3. **UI iPad** umfasst 29 Fälle. Im Vollbild mit mindestens 900 pt Querformatbreite prüfen. Der zusätzliche Vergleich prüft die Auswahl bei Suche, Stilwechsel und Rückkehr in die breite Aufteilung. Die sechs weiteren Spaltentests verwenden die bestehende adaptive Navigation.

Beide UI-Auswahlen enthalten `CompactMovieListsUITests`, `CompactMovieListsAccessibilityUITests`, `MovieBacklogRecommendationsUITests`, `RatingDirectEntryUITests` und `MovieLibraryRefreshNavigationUITests`. Die aufgeschobenen UI-Abnahmen der früheren PRs bleiben separat offen.

### Aufnahmen und Sichtprüfung

Die neue Szene `-shell-ui-library-display` ist an eine aktive isolierte Debug-Shell im Simulator gebunden. Die lokale Sammlung und die Bildquelle bleiben beim Themenwechsel gleich. In der Variante `accessible` gelten 320 pt, AX3, erhöhter Kontrast, reduzierte Transparenz und reduzierte Bewegung. Die Testleiste gehört ausschließlich zur Fixture.

Die UI-Tests behalten die Vergleichsbilder mit `.keepAlways` im lokalen `Tests.xcresult`. Für die normale Liste entstehen `TMC-Themes-PR05-redCarpet-Gesehen` und `TMC-Themes-PR05-driveIn-Gesehen`. Weitere Bildpaare enden mit `Backlog` und `Schmal-AX3`, auf dem iPad zusätzlich mit `iPad-Split`. Das ergibt bei vollständigem Erreichen der Szenen sechs bzw. acht Bilder. Die Aufnahmen werden erst auf dem Mac erzeugt.

Zu prüfen sind die tatsächlich gerenderten Segmentfarben, Überlagerungen nativer Menüs, Listeneinzüge, Posterbeschnitt, Lesbarkeit langer Quellen, Fokus bei Bildschirmtastatur, getrennte Tippziele und VoiceOver-Reihenfolge. Der Ordner je Lauf unter `~/TMC-Simulatortests` enthält lokal das Buildprotokoll und das Xcode-Ergebnis. Das weiterzugebende ZIP enthält nur die Auswertung `Ergebnis.json`.

## Commit

`feat(library): theme watched and backlog layouts with distinct rating badges`
