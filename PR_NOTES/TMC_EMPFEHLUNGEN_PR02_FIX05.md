# TMC-Empfehlungen · PR 02 · FIX05 · 15.12.2026

FIX05 baut auf FIX04 auf. Marc meldet `zwei` und `start` als erfolgreich.
Die alten Läufe über alle UI-Tests bleiben eine separate Bestandsaufnahme.
Der Unit-Nachweis für die Entwurfsablage aus FIX04 ist offen.

## Suche auf FIX04

Im Debug-Lauf `20261215T121815Z-pr02-suche-f388b4b9d7e1` bestanden
die beiden Fälle aus `MovieSearchProgressUITests`, die sechs Fälle aus
`MovieSearchRefinementUITests` und drei Fälle aus
`ShellViewportGestureTests`. In den beiden weiteren Tests zeigte
`xcodebuild.log` folgende Hindernisse.

### Drehen bei offener Tastatur

`AppShellLayoutInteractionUITests.testDiscoveryKeyboardRotationAndTabRoundTripsPreserveSearchWithoutCoveringItsField`
scheiterte in Zeile 11095 des Logs. Bei 874 × 402 Punkten endet die Navigation
bei 104. Der Clubkopf beginnt bei 69, überlappt sie also um 35 Punkte.
Die Prüfung mit unverändert zwei Punkten Toleranz vergleicht 71 mit 104.
Das Feld selbst reicht von 136 bis rund 158, die Tastatur beginnt bei 238.

Die bisherige Ausnahme für den Tastaturbereich lag innerhalb des Insets.
`AppShellView.discoverStack` bezieht den Inset jetzt ein. In
`MovieSearchView` nimmt der Bereich unter dem Feld die verfügbare Höhe an.
`MovieSearchResultsContentView` bringt den Leertext in einen eigenen
Scrollbereich. Bei offener Tastatur sinkt sein oberer Abstand auf acht
Punkte. Die Ergebnisliste behält ihre eigene Tastaturreserve. Der Test
prüft nach beiden Drehungen zusätzlich, dass die Tastatur sichtbar bleibt
und das Feld nicht verdeckt. Die vorhandene Kopfprüfung bleibt unverändert.

### Weg von der Besetzung zu den Streaming-Anbietern

`SearchResultDetailHierarchyUITests.testSearchPersonTrailerProviderAndCountryUseTheirActualRoutesOffline`
scheiterte in Zeile 13431. Der Kopf der Besetzung ließ sich öffnen.
Das Ziel `movie.detail.person.910100` hatte zunächst die Oberkante 722
und anschließend 40-mal 592. Bei Höhe 56 und sichtbarer Fläche von
116 bis 874 lag es im Fenster. XCTest meldete es dennoch als nicht
antippbar. Die nachfolgenden Routen wurden in diesem Lauf nicht erreicht.

`MovieMetadataCastSectionView` trennt den Kopfbutton vom adaptiven
Raster. Der Kopf beschreibt den Aufklappzustand und berücksichtigt
„Bewegung reduzieren“. Jede Person behält ihre ID, Rolle und Aktion.
Der bestehende Test prüft Aufklappzustand und getrennte Bedienflächen,
tippt die Person tatsächlich an und prüft Ziel, Trailer, Land und Link.
`WatchProvidersRegionPickerView` gibt der Automatik eine feste Kennung.
Der Test prüft zusätzlich den Textanfang „Automatisch“ am Button selbst.
Die Suche nach einem darunterliegenden Textelement entfällt. Es gibt
keinen Koordinatentipp als Ersatz für ein unerreichbares Ziel.

## Gruppen auf FIX04

`20261215T122811Z-pr02-gruppen-5cae05b6f93d` erreichte vier von zehn.
Die maximale Schriftgröße mit Gruppenwechsel, der Offlinefall mit
erhaltener Auswahl, die bestätigte Leere sowie die ungeprüfte
Einstellungsübersicht bestanden.

| Methode in AppShellGroupDiscoveryUITests | Zeile im Log | Letzter Schritt vor dem Stillstand |
|---|---:|---|
| `testConfirmedUnavailableGroupCannotBeSharedDeletedOrActivated` | 11496 | Scrollen zur Freigabe. Hauptthread laut XCTest 30 Sekunden beschäftigt. |
| `testInFlightGroupCheckKeepsCachedGroupAndNeverShowsConfirmedEmpty` | 11587 | Scrollen zum laufenden Prüfstatus. Gleiche Hauptthreadmeldung. |
| `testPrivateSuccessRemainsUsableWhenSharedScopeFails` | 12028 | Scrollen zum Teilstatus. UI-Abfrage läuft ab. |
| `testRetryPerformsRealReaderRefreshAndEnablesVerifiedCloudActions` | 12236 | Wiederholung erfolgreich, danach Scrollen zum Wechsel. UI-Abfrage läuft ab. |
| `testSettingsSeparatesCompleteGroupErrorFromMovieAndMemberSyncErrors` | 12351 | „Fertig“ im Gruppenblatt vor dem Öffnen der Einstellungen. UI-Abfrage läuft ab. |
| `testSharedSuccessRemainsUsableWhenPrivateScopeFails` | 12598 | Scrollen zum Teilstatus der anderen Quelle. UI-Abfrage läuft ab. |

In allen sechs Fällen fehlt die Ruhemeldung der App, in fünf zusätzlich
der Abschluss der Animationen. Das Archiv enthält keinen Stack des
Hauptthreads. Eine konkrete SwiftUI-Ursache ist damit unbewiesen.

`GroupSettingsView` verwendet für die drei äußeren Abschnitte einen
VStack. Das vermeidet geschätzte Abschnittshöhen und das Einhängen
des Formulars beim Scrollen. Die mittlere Gruppenliste wurde bereits
gemeinsam aufgebaut. Die Freigabeprüfung, der Reader, die Retry-Aktion,
die Gestenspur, alle Zeitgrenzen und die zwölf möglichen Gesten bleiben
gleich. `AppShellGroupDiscoveryUITestCase` und die Messhilfe in
`AppShellUITestCase+MeasuredActions` protokollieren Szenario,
Zielgeometrie, Antippbarkeit und die Schritte vor und nach Geste bzw.
„Fertig“. Keine neuen Aufrufe von CloudKit, TMDb oder Bilddiensten.

## Nachweise auf FIX05

Der mitgelieferte Nachlauf prüft die Projektbasis vor dem Start.
`unit` verwendet die vorhandene Auswahl `filmfreaksTests` des Projekts.
Insbesondere bleiben die drei neuen Fälle von `RatingDraftPersistenceTests`
für das gemeinsame Verzeichnis, Schreibfehler und abweichende gelesene
Bytes zu prüfen. Für PR02 gehören die Tests von Discovery-Service,
Fortschritt, Cache-Schlüssel, Shelf-Loader, Repository, Suchmodell und
Präsentation weiterhin zur vollständigen Unit-Auswahl.

`suchprobe` prüft die beiden Suchfälle. `gruppenprobe` prüft den
privaten Erfolg bei ausgefallener geteilter Quelle. Die vollständigen
Auswahlen `suche` und `gruppen` bleiben unverändert. Später auch
`MovieDetailHierarchyUITests.testDisclosuresPreserveMoviesRatingsAndAnExistingDraft`
und `SearchResultDetailHierarchyUITests.testSearchDisclosuresDoNotChangeCollectionRatingsOrDrafts`
über den isolierten UI-Gesamtlauf gegenprüfen. Die neu angehängten
Diagnosen ersetzen keine Assertion. Es liegt kein nativer FIX05-Lauf
vor. Befehle und Prüfstand stehen im Prüfprotokoll des Pakets.
