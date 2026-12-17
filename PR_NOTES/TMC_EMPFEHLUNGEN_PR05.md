# TMC-EMPFEHLUNGEN-PR 05/11 · Gründe, Abwechslung und ähnliche Filme zeigen

Stand 17.12.2026 auf dem gelieferten PR04-Projekt. App, Target und Scheme
heißen `filmfreaks`. Die Rangformel und ihre Version bleiben unverändert.

## Änderungen im aktiven Weg

| Bereich | Typen und Verhalten |
|---|---|
| Auswahl | `MovieRecommendationRanker`, `MovieDiscoveryStoredResponse` und `MovieDiscoveryShelfValue` bereiten die beiden Folgen aus denselben Punkten vor. Die zusätzliche `MovieDiscoveryExploration` bleibt im Fenster. |
| Bedienung | `MovieSearchViewModel`, `MovieSearchClubModeButton` und `MovieSearchDiscoverySectionHeaderView` halten Modus, Anker und neutralen Untertitel getrennt vom öffentlichen Abruf. |
| Karte | `MovieSearchView` reicht über `MovieSearchIdleContentView`, `MovieSearchDiscoveryShelfView` und `MovieSearchDiscoveryCardView` das passende `MovieSearchDiscoveryItem` weiter. `MovieSearchRecommendationCardView` trennt `MovieSearchClubReasonView` von `MovieSearchCardMetadataView`. `MovieSearchCardActionsView` ergänzt nur hier das Menü. |
| Detail | `MovieSearchDetailDestination` und `MovieSearchView+Presentations` öffnen das bestehende `SearchResultDetailView`. `SearchResultRecommendationFocus` wartet auf die Darstellung von `MovieRecommendationsPresentation.make` oder den Abschluss ohne Vorschläge. `MovieMetadataLoadCoordinator` meldet die laufende Revalidierung. `MovieRecommendationsSectionView` behält seinen bisherigen Datenweg. |
| Schreiben | `MovieSearchActionContext` und die Prüfung der aktuellen Karte schützen Menüaktionen. `handleAdd`, `MovieSearchCollection.add` und `MovieStore+QuickAdd` bleiben für `nil` und `didInsert` zuständig. Über `MovieStoreDependencies` sind Uhr und optionale Nachladung lokal ersetzbar. |
| Isolation | `AppShellUITestFixture` aktiviert `AppShellUITestRecommendations` ausdrücklich. `AppShellUITestRecommendationData`, lokaler Discovery-Dateicache, lokale Details und Anbieter, Bilder und QuickAdd ersetzen Livezugriffe. Der Sitzungsstart nutzt `AppShellUITestSessionSeed` über `AppShellUITestCollectionSeed`. |

Die älteren separaten Empfehlungen und deren Cache sind kein zweiter
Einstieg. Kein neuer Store, kein Profilwechsel, keine Ausblendung, keine
Änderung an Postergröße, Cachefristen, Cloudformat, Testplan oder Sprache.

## Kontrollbeispiel

Zwei Mitglieder geben „Nachtzug“ 9 und „Küstenlicht“ 5 Punkte. Zu
„Morgenrot“ gibt es nur Text. Die persönliche Mitte beträgt jeweils 7.
„Blaue Stunde“ (951001) kommt von „Nachtzug“ und „Morgenrot“ und steht
auch in der beliebten Reihe. Nur im Club sind beide Ursprünge und das
gestützte Genre Action zu sehen. Für „Morgenrot“ wird keine Zustimmung
behauptet.

„Winter am Fluss“ (951002) erreicht `10/11 × (1 + 2/27) + 1/90 = 2933/2970`,
„Kleine Umwege“ (951003) erreicht `1 − 2/27 − 1/90 = 247/270`.
Nach „Blaue Stunde“ kostet die Wiederholung von Quelle und Genre den
ersten dieser beiden Filme 0,05 im Standard und 0,22 bei Abwechslung.
Nur im zweiten Fall rückt „Kleine Umwege“ davor. Rückschalten stellt die
ursprüngliche Folge wieder her. Nach Annahme von 951001 im Backlog
erscheinen in beiden Fällen die IDs 951002 bis einschließlich 951013.

## Testzuordnung für Debug mit DataSafety

| Neue Suite | Fälle | Prüfziel |
|---|---:|---|
| `MovieSearchClubExplanationTests` | 5 | Einzelquelle, Similar, Originalplätze, Widerspruch, Genre, allgemeine Belege und Vielfalt |
| `MovieSearchClubModeTests` | 3 | Rückkehr samt Anker und Fristen, Fenster, Aktivierung, Fehler und Leere ohne erneuten Abruf |
| `MovieSearchDiscoveryItemTests` | 3 | Reihenbindung, veraltetes Menü, Bestandswechsel und abgelaufene Teildaten |
| `SearchResultRecommendationFocusTests` | 3 | Zielbindung, Verbrauch, Abbruch, ausgetauschtes Sheet und späte Aktionen |
| `MovieRecommendationRevalidationTests` | 1 | Detailcache ohne Treffer, genau eine laufende Aktualisierung, genau ein Sprung |
| `AppShellRecommendationFixtureTests` | 3 | Keine erneute Befüllung, lokaler Dienst und QuickAdd, Anbieter und Detailvorschläge |
| `MovieSearchRecommendationsUITests` | 5 | Quellen und reversible Auswahl, gezieltes und normales Detail, Schließen während des Ladens und leeres Folgeziel, Backlog mit Nachrücken, schmale Breite und höchste Schriftstufe |

Der UI-Lauf wählt `-shell-ui-recommendations`. Die Zusätze
`-shell-ui-recommendations-hold` und `-shell-ui-recommendations-narrow`
steuern die zurückgehaltene Antwort sowie 320 Punkte mit maximaler Schrift
und reduzierter Bewegung. Nur das aktivierte Szenario zeigt lokale Messwerte.

## Offene native Abnahme auf dem Mac

1. Nach der Installation mit Xcode den Simulator als Ziel wählen.
   Debug und Release für `filmfreaks` bauen. Keinen Test auf einem iPhone starten.
2. Im Projekt `Tools/TMCSimulator/TEST.command` mit `unit` und einem eigenen
   iOS-Simulator ausführen. Die sechs neuen Unit-Suiten und die bisherigen
   `MovieRecommendationsPresentationTests` sowie
   `MovieMetadataLoadCoordinatorRecommendationsTests` müssen grün sein.
3. Im Lieferordner `SUCHE.command` öffnen. Denselben Simulator wählen.
   Erwartet werden fünf neue Fälle und die unveränderten
   `MovieSearchProgressUITests` (2), `MovieSearchRefinementUITests` (6)
   sowie `SearchResultDetailHierarchyUITests` (3). Alle 16 müssen bestehen.
4. `summary.json` und `tests.json` sowie die getrennte Umgebungsprüfung in
   `observation.json` kontrollieren. Sprache unverändert, keine
   CFPreferences-Zugriffsfehler. Bei Fehlern den Terminaltext, das
   `TMC-UI-Ergebnis.zip` oder die drei JSON-Dateien mit `xcodebuild.log`
   und die Xcode- und Simulatorversion melden.
5. VoiceOver und reale Geräte bleiben manuell offen. Titel, TMDb-Wert,
   Grund und Aktionen in sinnvoller Reihenfolge jeweils einmal hören.
   „Mehr dazu“ und den Modus umschalten, die Rückmeldung prüfen und mit
   reduzierter Bewegung gezielt zum Abschnitt wechseln. Auch Entdecken,
   Suchblatt und schmale iPad-Darstellung prüfen.

Kein neuer Full-Lauf als Voraussetzung für diese gezielte Prüfung.
Die bisherige Messmatrix und die historischen Abnahmen gelten unverändert.
