# Empfehlungen PR 02 · FIX11 · 16.12.2026

## Stand beim Einspielen

Das Paket baut auf dem installierten PR02-FIX10 auf. Der Nutzer meldet
die Unit-Suite als bestanden. Der neue UI-Export enthält 13 ausgeführte
Methoden. Bestanden haben der Filmwechsel im Kalender mit Übergabe zur
Bewertung, die Behandlung fehlender, ungültiger und entfernter Push-Ziele
sowie die Aktualisierung mit angehaltenem Lesevorgang. Der Test der
Wischgeste im Kalender ist ein eigener, fehlgeschlagener Fall.

## Zuordnung der zehn offenen Methoden

Die genauen XCTest-Kennungen stehen in `Nachlauf/Auswahl.json`.

| Auswahl | Testklasse und Vorgang | Befund auf FIX10 und Änderung in FIX11 |
|---|---|---|
| `detail` | `AppShellNavigationUITests` · fünf Bereiche | Vor den Tabwechseln fehlte die Aktion zum Bewerten. Der native Split trägt das Detail direkt. |
| `detail` | `MovieLibraryRefreshNavigationUITests` · explizites Zurück und native Spaltenrückmeldung, zwei Fälle | Beide scheiterten schon bei der ersten Rückkehrtaste. Kompakt folgen Sichtbarkeit und Spaltenwunsch demselben Zustand. Der Test verlangt zusätzlich genau ein montiertes Detail und eine nicht mehr bedienbare Liste. |
| `sichern` | `MovieNightCompletionRatingUITests` · interaktives Schließen im Kalender | Die Wahl „ohne Film“ war sichtbar. Nach dem Ziehen fehlten Formular, Auswahl und Rückfrage. Das modale Blatt schützt das aktuelle Formular. Der Test verlangt beide Entscheidungen und nach „Weiter bearbeiten“ weiterhin die Wahl und keinen gespeicherten Abschluss. |
| `sichern` | `AppShellPrecisePushHandoffUITests` · Push und `AppShellSettingsRatingHandoffUITests` · Einstellungen, zwei Fälle | Beide blieben nach Freigabe mit `write/cocoa-513` im Editor. Die Bereinigungsprobe trennt die Schreibfehlerinjektion ab und prüft das Weiterschreiben ohne Koordinatentipp in die rechte untere Ecke. |
| `gross` | `ClubHomeAdaptiveAppearanceUITests` · Jahresziel | Nach den Gesten 6, 21 und 37 sprang das Ziel jeweils rund 6.687 Punkte zurück. Der Helfer nutzt Platz neben dem Ziel und wechselt bei einem großen Rücksprung weiter ins Innere. |
| `gross` | `ClubRatingDraftPresentationUITests` · Entwurf und `RatingContinuationUITests` · Bewertungsfolge, zwei Fälle | Beide erreichten den Editor. Sein Kommentarfeld war 514 Punkte hoch, der nutzbare Ausschnitt etwa 130. Ab 44 × 44 sichtbaren Punkten wird bei diesem überhohen Textfeld die echte Bedienbarkeit geprüft. Der exakte Entwurfstext bleibt Pflicht. |
| `gross` | `StatsPresentationUITests` · maximale Schrift | Das Statistikmenü öffnete sich. Beim Filter „Letzte 30 Tage“ wechselte die feste Geste 40-mal zwischen zwei Positionen. Der Helfer zielt mit langsamem Auslauf vom linken Außenabstand auf die gemessene Mitte und verkürzt den Zug nach Richtungswechseln. |

## Technische Grenzen

Alle drei Filmfälle meldeten `Spalte=detail`, ein montiertes Detail, eine
bedienbare Liste und keine Rückkehrtaste. Das protokolliert eine
Abweichung zwischen Anforderung und Darstellung. Die interne Entscheidung
von SwiftUI ist daraus nicht ablesbar. `AppMoviesSplitView` behält einen
Split und eine Detailidentität je Auswahl. `MovieLibraryNavigationUITestCase`
meldet zusätzlich Layout und Zahl der Navigationsleisten.

`MovieNightCompletionFormModel` führt den Schutz und die Rückfrage.
`MovieNightCompletionFormView` und `MovieNightDetailSheet` reichen nur die
aktuelle Zuständigkeit weiter. `MovieNightDismissalGuard` prüft die
Präsentationsbeziehung und stellt nur seinen eigenen Delegate-Wechsel
zurück. Die Ursache des früheren Verschwindens im UIKit-Ablauf bleibt
ohne native Beobachtung offen.

`RatingDraftUITestDraftFileAccess` kann beim aktivierten Fehlerschalter
denselben Cocoa-Code wie ein Schreibzugriffsfehler liefern. Der Buildlog
zeigt in beiden Fällen den Tipp bei 90 Prozent der Breite und Höhe. Das
tatsächlich getroffene Element ist unbekannt. Die Änderung an
`AppShellUITestControls` betrifft nur `-shell-ui-hold-draft-cleanup`.
`AppShellUITestCase+HeldRating` prüft die gehaltene Operation, den Text
vor und nach dem Ergänzen und später den Dateinachweis `rebased`.
Bei erneutem 513 ist der Dateipfad innerhalb der isolierten Fixture weiter
zu untersuchen. Die Tests für gewollte Schreibfehler und Retry bleiben aktiv.

`ClubScrollViewport`, `AppShellUITestCase+ClubScrolling` und
`AppShellUITestCase+MeasuredActions` begrenzen die Gesten auf die
betroffenen Tests. Ob der Scrollindikator die großen Sprünge auslöste,
lässt sich nicht aus den Koordinaten beweisen. Die Statistik protokolliert
jetzt auch den Zielrahmen. Die vorhandenen Versuchsgrenzen, fachlichen
Assertions und Zeitlimits bleiben erhalten.

## Noch auf dem Simulator zu prüfen

- `unit` enthält den neuen Test `MovieNightCompletionFormWindowTests/blockedCalendarSwipeKeepsTheDraftAndRestoresOnlyItsOwnDelegate`. Er prüft Formular und Delegate mit lokalen Objekten. Der echte Sheet-Vorfahre wird erst im UI-Lauf geprüft. Die Fenster- und Recovery-Tests decken außerdem laufende und bereits angenommene Aufträge ab.
- `fix11` prüft die zehn Fälle der Tabelle. `kontrolle11` enthält die drei erweiterten bzw. bestehenden `ShellViewportGestureTests`, die bisherigen positiven Wege und die gewollten Fehlersituationen.
- `ipad` prüft den permanenten Split, Größenwechsel und die Kontextleiste im breiten Simulator. Die weitere Abnahme umfasst Bearbeitung, Terminplanung und beide Abstimmungswege mit demselben Schließhelfer sowie den Gesamtlauf `full`.
- Für FIX11 liegt noch kein Apple-Build oder Simulatorergebnis vor. Es gibt keine Änderung an Empfehlungen, Testplan, globaler Sprache, Sync, Datenformaten oder Messmatrix.
