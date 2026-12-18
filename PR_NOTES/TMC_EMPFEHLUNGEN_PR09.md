# TMC-EMPFEHLUNGEN-PR 09/11 · Aus eurem Backlog

Stand 18.12.2026 · Roadmap 7 · App, Target und Scheme `filmfreaks`

Marc hat `unit` und `suche` für PR08 als fehlerfrei gemeldet. Die
1.087 Prüfpfade der PR08-Auslieferung stimmen mit dem Eingang überein.
Die bisherigen Abnahmen einschließlich FIX10 und Messnachtrag zu
Abschluss-PR 5 bleiben erhalten. Es gibt keine neue Vollabnahme.

## Bedienung

1. In **Filme → Backlog** eine normale Sortierung wählen und bei Bedarf
   suchen oder „Vorgeschlagen von“ setzen.
2. Unter **Filter & Sortierung → Aus eurem Backlog** die Option
   **Nach Clubgeschmack** einschalten. Dieselben Filme werden anhand der
   gemeinsamen Bewertungen geordnet. Ohne belastbare Passung bleibt die
   vorherige Reihenfolge mit einem Hinweis erhalten.
3. „Details“ zeigt den Grund direkt. In „Liste (kompakt)“ und „Cover-Grid“
   öffnet „Warum?“ den Beleg. Das Antippen des Films öffnet sein Detail.
4. Erneut auf „Nach Clubgeschmack“ tippen oder eine normale Sortierung
   wählen. Auch die zuvor aktive Sortierung beendet die Clubansicht.

## Betroffene Typen

| Bereich | Verantwortung |
| --- | --- |
| `MovieLibraryView` mit Layout, Lifecycle, Presentation und Content-Erweiterungen, `ContentHeaderView`, `ContentControlsBarView` | Fensterwahl, Modus- und Aktivierungsprüfung, Sortier-Bindings, identischer Stand für Anzahl und Darstellung |
| `MovieStore.libraryRevision`, `ContentBacklogTaste`, `ContentMovieItemsQuerySignature`, `ContentMovieItemsInputSignature` | Sofortige Sperre, PR01-Freigabe, vollständiger Vergleich bei gleicher Filmzahl und Wiederverwendung identischer Eingaben |
| `ContentMovieItemsModel`, `ContentMovieItemsSnapshotBuilder`, `MovieSearchIndexCache` | Bestehende asynchrone Erzeugung samt Generation, reguläre Filter, Stand der Mitglieder, injizierbare Such-Locale |
| `MovieBacklogRanking`, `MovieBacklogMatch`, `MovieBacklogReasons` | UUID-Konflikte im Gesamtbestand, PR01-Clubprofil, lokaler PR03-Rechner, neutrale Position und maximal ein belegter Grund |
| `ContentMovieItem`, `ContentMainAreaView`, `ContentMoviesListSection`, `ContentPosterGridMovieLink`, `ContentBacklogHeading`, `ContentBacklogReasonView` | Hinweis und Erklärungen im vorhandenen Host, getrennte Aktionen, Einstellungen und Barrierefreiheit |
| `AppShellUITestConfiguration`, `AppShellUITestFixture`, `AppShellUITestStage`, `AppShellUITestClubData`, `AppShellUITestBacklogTaste` | Ausschließlich isolierte DEBUG-Shell mit `-shell-ui-backlog-taste`, festen Rohdaten und lokaler Uhr |

Die fachlichen Regeln und von Hand gerechneten Werte stehen im
[Empfehlungsvertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md).
`MovieSortOption.options(for:)`, Filterregeln, Auswahlresolver und die
PR01/03-Formeln bleiben unverändert. Kein Eingriff in Testplan, Schema,
Signing, Deployment, Buildkonfiguration, globale Sprache, Cloud- oder
Metadatentransporte, Persistenzformate, Journal oder Entwürfe.

## Testzuordnung

| Suite | Prüfziel |
| --- | --- |
| `ContentMovieItemsSnapshotBuilderTests` einschließlich `+Club` | Suche und vorschlagende Person, vollständige Runde, leere Treffer, vier Merkmalsarten ohne TMDb-ID, Singular und Plural, doppelte Namen, verdeckte UUID-Konflikte, gemischte Aktivierungen, unzureichende Daten |
| `ContentMovieSortingSnapshotTests` einschließlich `+Club` | Alle sechs Permutationen von positiv, unbekannt und negativ, Gleichstände nach Ausgangssortierung, Widerspruch und Ausgleich, unterschiedliche UUIDs trotz gleicher TMDb-ID, Detail- und Wischziel, fehlende eigene Bewertung |
| `ContentMovieItemsModelTests` mit `+Taste` | Aktivieren und Ausschalten, unveränderte Eingaben, gleich große Änderungen an Genre, Keyword, TMDb-ID, Gruppe, Zeitstempel, Besetzung, Mitgliedschaft oder Aktivierung |
| `ContentMovieItemsModelTests+TasteRaces` | Neue Publikation vor dem View-Update, identische Wiederholung, gehaltener Auftrag bei Ausschalten, Transfer und A → B → A |
| `ContentMovieItemsModelTests+TasteIsolation` | Lokale Stores, Dateischreibzähler, Journal, Transportschnittstellen und beide ursprünglichen Listen vor, während und nach der Clubansicht |
| `ContentMovieSortRulesTests` | Unveränderte exakte Optionslisten und Standardsortierungen |
| `MovieBacklogRecommendationsUITests` | Zwei Shell-Fälle für drei Ansichten, Beleg „Mira Wolf“, UUID und beide Rückwege zu „Titel A–Z“ |
| `CompactMovieListsUITests` und `MovieLibraryRefreshNavigationUITests` | Vier bestehende Listenfälle und zwei bestehende Navigationsfälle einschließlich Refresh |

`ContentBacklogClubExample` verwendet feste IDs und Zeiten aus der kleinen
Clubhistorie. Die Shell hat zwei Mitglieder und vier bewertete Filme. Sie
liefert keine vorgefertigte Reihenfolge. „Am Kanal“ endet auf `0021`, ist
neuer und steht alphabetisch vorne. „Helle Nacht“ endet auf `0022`, hat
keine TMDb-ID und teilt die Regie mit zwei gut bewerteten Filmen. Die
Clubansicht muss ihn nach vorne holen. Die Messmatrix bleibt getrennt.

## Offen auf dem Mac

1. Mit `INSTALL.command` installieren. `Tools/TMCSimulator/TEST.command`
   aus dem aktualisierten Projekt im Modus `unit` ausführen. Debug,
   `TMC-Deutsch`, dedizierter iOS-Simulator und DataSafety mit lokalen
   Ressourcen. Alle Unit-Tests müssen ohne Fehler und Auslassungen bestehen.
2. Nach sauberem Umgebungsbefund `BACKLOG.command` im entpackten
   Lieferordner ausführen und dasselbe Projekt wählen. Erwartet wird
   „Auswahl backlog bestätigt · 8 UI-Tests bestanden.“ Die Auswahl
   `--clubgeschmack` begrenzt einen Diagnoseversuch auf die zwei neuen
   Fälle. Die Starter ändern weder Testplan noch Projektwerkzeuge.
3. Je Lauf `observation.json` mit `languageOrderChanged == false` und
   `preferencesErrorLines == 0` prüfen. Einen offenen Vergleich, fehlende
   Testfälle und Runnerabbrüche getrennt vom fachlichen Ergebnis melden.
   Keine Liveumgebung, produktiven Dateien oder Defaults, Netzabfragen
   oder physischen Geräte für automatisierte App-Tests.
4. Im isolierten Szenario schmale Breite und große Schrift prüfen. Mit
   VoiceOver den Zustand des Menüs, Hinweis und „Warum?“ je Film prüfen.
   Erhöhter Kontrast, reduzierte Bewegung, Bewertung und Kontextmenü
   müssen benutzbar bleiben. Bei aktiver Suche bis null Treffer tippen,
   dann löschen. Die Tastatur soll bedienbar bleiben. „Gesehen“ und
   Backlog sollen ihre eigenen Scrollpositionen behalten. Auch einen
   Wechsel zu „Meine Bewertung fehlt“ und zurück prüfen.

Bei Fehlern den Laufnamen und das UI-Ergebnis-ZIP oder `summary.json`,
`tests.json`, `observation.json` und `xcodebuild.log` zurückgeben, soweit
vorhanden. Bei einem Installationsabbruch den Terminaltext einschließlich
des Sicherungspfads aufbewahren. In dieser Linux-Umgebung wurden weder
ein Xcode-Build noch Swift- oder UI-Tests ausgeführt.
