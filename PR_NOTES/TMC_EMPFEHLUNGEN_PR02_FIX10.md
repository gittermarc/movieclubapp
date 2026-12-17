# Empfehlungen PR 02 · FIX10 · 16.12.2026

## Auswertung

Die drei Simulatorläufe auf FIX09 bestätigen die Korrektur des
Compilerfehlers. Die 13 roten UI-Methoden haben Ergebnisse im Testbaum.
Der Unit-Lauf war erfolgreich. Für die eine CFPreferences-Meldung liegt
nur die Anzahl vor. Weder der betroffene Prozess noch die Defaults-Domain
lassen sich daraus bestimmen.

## Zuordnung der 13 UI-Fälle

| Auswahl | UI-Suite und Fall | Befund und Korrektur |
|---|---|---|
| wege | `AppShellNavigationUITests` · fünf Bereiche | Im geöffneten Filme-Tab blieb die Bewertungsaktion unerreichbar. Der Split erhält den für den aktuellen View-Body gelesenen Spaltenwert. |
| wege | `MovieLibraryRefreshNavigationUITests` · explizites Zurück und native Rückmeldung, 2 Fälle | Beide bestätigten Filmauswahl und angeforderte Detailspalte. Die Liste war noch bedienbar, die Zurücktaste fehlte. `AppMoviesSplitView` verwendet `AppShellState.movieSplitColumnBinding`. Die Diagnose meldet auch montierte Details. |
| wege | `AppShellRefreshRecoveryUITests` · Pull | Während des angehaltenen Lesens stieg der Rückgabezähler von 0 auf 1. `AppShellView.refreshCollection` wartet über `awaitUserPull` auf den angenommenen Auftrag. Wie SwiftUI die Geste beendet hat, geht aus dem Log nicht hervor. |
| wege | `AppShellPrecisePushUITests` · entferntes Ziel | Fehlende und ungültige IDs erreichten die Aktivität. Beim entfernten Film erschien die passende Meldung, nach OK fehlte der Aktivitätstitel. `AppShellState+Push` und `AppShellView+Destinations` trennen den Pfadwechsel von der Alert-Freigabe. Der Termin folgt im gleichen Test. |
| wege | `AppShellPrecisePushHandoffUITests` und `AppShellSettingsRatingHandoffUITests` · Navigation beim Speichern, 2 Fälle | Die Entwurfsentfernung war angehalten. Nach Freigabe blieb der Push im Editor bzw. die Einstellungen fehlten. `RatingDraftEditor` und `MovieRatingFlowSession` warten auf die aktualisierte Entwurfsbasis. Die genaue frühere Fehlermeldung der Dateiablage ist unbekannt. |
| gesten | `ClubHomeAdaptiveAppearanceUITests` · Jahresziel | Die Oberkante des Ziels sprang von rund 1.114 auf 7.801 Punkte. `ClubScrollViewport` erlaubt bei gemessener großer Entfernung auf der Club-Seite Schwung. In Zielnähe bleiben die kurzen Gesten. |
| gesten | `RatingContinuationUITests` · übereinanderstehende Aktionen | Vor dem Öffnen des Editors lag das Startziel bei rund 8.021 Punkten. 24 Gesten schafften je 164 Punkte. Die 25. lief in einen Timeout. Derselbe Club-Helfer korrigiert die Anfahrt. |
| gesten | `ClubRatingDraftPresentationUITests` · großer Titel | Bei 40 Gesten blieb das Kommentarfeld auf gleicher Höhe. Der Helfer berücksichtigt die oberste Zeile der festen Speicherleiste und wechselt bei Stillstand Startbahn und Höhe. |
| gesten | `MovieNightCompletionRatingUITests` · interaktives Schließen | Der Versuch löste keine sichtbare Rückfrage aus. Die Geste reicht vom Titel bis ins Formular. Die Wahl ohne Film wird vor und nach „Weiter bearbeiten“ geprüft. |
| gesten | `MovieNightEditUITests` · lokaler Backlogfilm | Nach dem Scrollen ging das Ziel verloren. `MovieNightCompletionUITestCase` filtert über das vorhandene lokale Suchfeld nach 2025. Film-UUID, Titel und Übergabe bleiben geprüft. |
| gesten | `StatsPresentationUITests` · maximale Schrift | Nach der Geste am unteren Menürand verschwand das Menü vor der Filterprüfung. Die Wischgeste startet auf einer inneren erreichbaren Zeile und korrigiert bei Bedarf die Richtung. |

Die vollständigen Methodennamen stehen in `Nachlauf/Auswahl.json`.
Die Fehlerursachen einzelner UIKit- und SwiftUI-Übergänge sind aus
den Protokollen allein nicht abschließend belegt. Die bestehenden
Erwartungen und Zeitlimits bleiben erhalten.

## Zusätzliche Abdeckung

- `AppMovieNavigationTests` prüft alte und aktuelle Spaltenwerte, native Rückmeldung und Wiederöffnen.
- `AppRefreshCompletionDeliveryTests` prüft Abbruch nach Annahme, bereits abgebrochene Gesten und Entwertung bei A → B → A.
- `HandoffIntegrationRatingDraftTests` prüft die tatsächliche neue Eingabe nach angehaltener Entfernung, genau eine übernommene Bewertung, deren Basis nach frischem Lesen sowie getrennte Abbrüche und Wechsel der Editoraktivierung.
- `PushDeepLinkTargetTests` prüft die einmalige Meldung am richtigen Ziel und ihre Entwertung bei neuer Zustellung, Zurück, Tab- oder Aktivierungswechsel.
- `ShellViewportGestureTests` prüft die gemessenen Entfernungen und eine modellierte mehrzeilige feste Leiste.

`AppShellUITestDraftCheckpoint` verifiziert in den betroffenen Debugfällen die
zurückgelesene Datei. `AppShellUITestFixture` und `AppShellUITestControls`
reichen nur Phase und anonymisierte Fehlercodes an die UI-Prüfung weiter.
Das erneute Öffnen muss die spätere Texteingabe zeigen und die Datei muss
eine Bewertungsbasis enthalten. Cache, TMDb, CloudKit und Liveumgebung
werden dafür nicht verwendet.

## Ausstehend

Die native Prüfung von PR02-FIX10 ist offen. Der externe Nachlauf exportiert
bei einem auffälligen Unit-Lauf auch die verfügbaren Einzelberichte als ZIP.
Installation, Rücknahme, Werkzeugnachweise und die Reihenfolge der Läufe
stehen in den beiden Anleitungen des Lieferpakets.
