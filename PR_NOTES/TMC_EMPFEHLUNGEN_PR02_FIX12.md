# Empfehlungen PR 02 · FIX12 · 16.12.2026

## Befund auf FIX11

Der Nutzer bestätigt die Unit-Suite. Im isolierten Lauf `fix11` bestanden
die beiden Entwurfsübergaben während des Speicherns, der Schutz vor
interaktivem Schließen des Kalenderformulars, die Club-Seite mit
Jahresziel und die Statistik mit maximaler Schrift. Die beiden Fehler
`write/cocoa-513` aus FIX10 traten in diesen Tests nicht erneut auf.
Der ursprüngliche Auslöser lässt sich daraus nicht sicher ableiten.

## Die fünf fehlgeschlagenen Methoden

| Auswahl | Klasse und Methode | Beobachtung |
|---|---|---|
| `detail` | `AppShellNavigationUITests/testFiveRealAreasRetainDiscoveryAndMovieDetailAcrossRepeatedTabChanges` | Im geöffneten Filme-Tab blieb die Bewertungsaktion unerreichbar. |
| `detail` | `MovieLibraryRefreshNavigationUITests/testExplicitBackAndPullToRefreshStayInBothListsAcrossAllThreeStyles` | Bereits beim ersten Öffnen fehlte die Zurücktaste. Die weiteren Listen- und Refreshschritte waren noch nicht erreicht. |
| `detail` | `MovieLibraryRefreshNavigationUITests/testNativeCollectionFeedbackIsNotReplayedAsDetailDuringRefreshOrTabChanges` | Nach der Suche fehlte dieselbe Taste vor der kontrollierten Spaltenrückmeldung. |
| `text12` | `ClubRatingDraftPresentationUITests/testLargeTextKeepsFullTitleExplicitResumeAndListReachable` | Das Kommentarfeld des geöffneten Entwurfs kam nach der siebten Geste nicht näher. |
| `text12` | `RatingContinuationUITests/testLargeTextStacksBothActionsAndGroupReaderStillHasItsOwnNavigation` | Der Editor der Bewertungsfolge erreichte dieselbe Position. Die nachfolgenden Prüfungen der Aktionsleisten und des Gruppenlesers blieben offen. |

## Ein konkretes Filmziel im permanenten Split

Bei allen drei Filmfällen zeigen die Meldungen eine angeforderte
Detailspalte, genau ein montiertes Detail, kompaktes Layout, eine
Navigationsleiste und eine weiterhin bedienbare Liste. Der Zurück-Knopf
fehlte. Die interne Entscheidung von SwiftUI ist im Log nicht sichtbar.
In früheren erfolgreichen Push-Tests war der Einstieg vom Club aus erfolgt.

`AppMoviesSplitView` registriert an der Sammlung ein
`navigationDestination(item:)` für `AppMovieSelection`. Das Ziel öffnet
den einzigen `MovieLibraryDetailDestination`. Die breite Standardspalte
stellt die leere Auswahl dar. Der native Split und die bisherigen
Toolbaraktionen bleiben erhalten. Vor der expliziten Rückkehr sichert
der bestehende Ablauf weiterhin einen offenen Bewertungsentwurf.

`AppShellState+MovieNavigation` trennt das sichtbare Ziel von der
behaltenen Auswahl. Eine native Rückkehr darf kompakt die Liste zeigen.
Ein neuer Filmauftrag erhält auch bei gleicher ID eine eigene Revision.
Ein inaktiver Filme-Tab, eine alte Revision oder eine fremde Aktivierung
können die aktuelle Anzeige über die Bindungen nicht umstellen. Die
UI-Fixture verwendet für die Spaltenrückmeldung denselben geprüften Setter.

Die beiden neuen Methoden in `AppMovieNavigationTests` prüfen das
Öffnen bei bereits aktivem Filme-Tab, Breitenwechsel, Rückmeldung und
erneutes Öffnen, explizite Rückkehr, inaktive Tabs, unzulässige
Zuweisungen und eine neue Gruppenaktivierung bei gleicher Film-ID.
`AppShellNavigationUITests` prüft kompakt zusätzlich die Zurücktaste und
das einzelne montierte Detail. `MovieLibraryNavigationUITestCase` meldet
bei Fehlern auch, ob Platzhalter und Bewertungsaktion vorhanden sind.

## Große Schrift

In beiden Protokollen des FIX11-Laufs stand die Oberkante des
Kommentarfelds bei den Messungen 8 bis 40 auf 955,67 Punkten. Der sichtbare
Bereich reichte von 183 bis 312,67. Keine der drei linken Positionen
führte von dort weiter. Der Vergleich mit FIX10 zeigt bei 955,67 und
898 Punkten jeweils Fortschritt durch einen kürzeren Zug rechts.
Welche Ansicht die linken Züge abfing, geht aus dem Export nicht hervor.

`ClubScrollViewport` verwendet nach drei erfolglosen linken Gesten
einen Zug über 52 Prozent der verfügbaren Höhe im Außenabstand. Die
rechte Seite ist nur bei mehr als 44 Punkten Abstand unterhalb des
sichtbaren Bereichs zulässig. In Feldnähe bleibt der Zug links.
Nach Bewegung beginnt die Folge von vorn. Die gleiche Grenze von 40
Gesten, der echte Hit-Test und der exakte Textvergleich bleiben erhalten.
`AppShellUITestCase+ClubScrolling` kennzeichnet die Messungen mit FIX12.
`ShellViewportGestureTests` prüft beide Stillstände, die Rückkehr zur
ersten Bahn und den Abstand zum sichtbaren Textfeld.

## Offene Prüfungen

Auf dem isolierten Simulator zuerst `unit`, dann `fix12` und nach
Erfolg `kontrolle12`. Die erweiterte Geometrieprüfung läuft in der
Kontrolle. Auf einem breiten iPad-Simulator folgen `ipad` und insbesondere
`AppShellContextVisibilityUITests/testIPadSplitChangesHeaderOwnerWithoutLosingMovieOrCreatingAnotherDetail`.
Bei einer abschließenden Gesamtabnahme bleibt `full` erforderlich.
Die tatsächlichen Systemrückmeldungen, das vollständige Durchlaufen der
Folgeschritte und der native Build von FIX12 bleiben offen.
