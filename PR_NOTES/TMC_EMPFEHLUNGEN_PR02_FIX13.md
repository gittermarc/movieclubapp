# Empfehlungen PR 02 · FIX13 · 17.12.2026

## Ausgangslage

Der Nutzer bestätigt `unit` auf FIX12. Im UI-Lauf bestanden
`AppShellNavigationUITests/testFiveRealAreasRetainDiscoveryAndMovieDetailAcrossRepeatedTabChanges`
und `RatingContinuationUITests/testLargeTextStacksBothActionsAndGroupReaderStillHasItsOwnNavigation`.
Bei den drei verbleibenden Methoden liegt der erste Fehler jetzt später.

## Testzuordnung für fix13

| Testklasse und Methode | Beobachtung auf FIX12 | Gezielte Prüfung |
|---|---|---|
| `MovieLibraryRefreshNavigationUITests/testExplicitBackAndPullToRefreshStayInBothListsAcrossAllThreeStyles` | Detail und explizite Rückkehr gelangen. Vor der ersten Geste scheiterte die Bedienbarkeit des Listencontainers. | Je ein Pull für Karten, kompakte Liste und Poster in Gesehen und Backlog. Während des Haltens bleibt die Zahl abgeschlossener Pulls unverändert. |
| `MovieLibraryRefreshNavigationUITests/testNativeCollectionFeedbackIsNotReplayedAsDetailDuringRefreshOrTabChanges` | Die kontrollierte Spaltenrückmeldung zeigte die Sammlung mit erhaltener Film-ID. Die gleiche Prüfung vor der Geste scheiterte. | Gefilterte Filmzeile als Startpunkt. Suche, Auswahl, Tabwechsel, Freigabe, erneutes Öffnen und explizite Rückkehr bleiben im Test. |
| `ClubRatingDraftPresentationUITests/testLargeTextKeepsFullTitleExplicitResumeAndListReachable` | Der erste Kommentar war nach 22 Gesten in einem 58 Punkte hohen Ausschnitt bedienbar. Beim vierten Entwurf sprang die Liste nach Zug 24 um 3.772 Punkte zurück. | In der langen Liste bei Entfernung zügig und in Zielnähe langsam scrollen. Den tatsächlichen Eintrag öffnen und den erwarteten Text prüfen. |

## Betroffene Typen

`MovieLibraryNavigationUITestCase` verwendet dieselbe Filmkennung zum
Öffnen und zum Ziehen. Die Existenz des Listenmarkers wird weiterhin
fünf Sekunden lang geprüft. Die Prüfung `isHittable` gilt jetzt der
konkreten Filmtaste im gefundenen Scrollbereich. Die Zuordnung folgt
dem im Projekt vorhandenen Ansatz aus `ShellScrollRoute+Viewport`.
Das Testprotokoll nennt Elementtyp und Geometrie, keine Titel oder
Suchtexte. `MovieLibraryPull` berücksichtigt die Ränder der sichtbaren
Zeile, die tatsächliche Posterspalte sowie die festen Leisten.
`MovieLibraryRefreshNavigationUITests` prüft weiterhin einen echten
Lesevorgang und genau einen Abschluss je Freigabe ohne paralleles Lesen.
Das frühere Scheitern vor der Geste belegt keinen Fehler des Refreshs.

`ClubScrollViewport` hält die Bahn in der Entwurfsliste vom rechten
Rand fern. Nur bei bekanntem, weit entferntem Ziel erlaubt die Hilfe
Schwung. Nach einer großen Gegenbewegung bleibt sie auf einer inneren
Bahn. Welches Element den Sprung auslöste, ist im Export nicht belegt.
`AppShellUITestCase+ClubScrolling` kennzeichnet die Messungen mit FIX13.
Die Grenze von 40 Zügen, echte Bedienbarkeit, Auswahl und genauer
Textvergleich bleiben bestehen.

`ShellViewportGestureTests/testOffsetWindowClipsListAndReversalShortensDrag`
enthält neue Prüfungen zu Karten, kurzer Zeile, versetzter Posterspalte,
verdeckten und fehlenden Zielen sowie zur Annäherung an den vierten
Entwurf. Diese Methode läuft in `kontrolle13`.

## Weitere Abnahme

Die drei Fälle zuerst mit `fix13` prüfen. Danach umfasst `kontrolle13`
die bisherige Kontrolle und die beiden auf FIX12 erfolgreichen Fälle.
Die 47 Methoden ersetzen die getrennte iPad- und Gesamtabnahme nicht.
Alle nativen Ergebnisse für FIX13 stehen noch aus. Es gibt keine
Änderungen an App-Code, Unit-Suite, Performance-Matrix, Scheme, Testplan,
globaler Sprache, Sync oder Produktdaten.
