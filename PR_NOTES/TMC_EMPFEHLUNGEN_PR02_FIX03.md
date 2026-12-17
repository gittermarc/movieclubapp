# TMC-Empfehlungen · PR 02 · FIX03 · 15.12.2026

## Befund auf FIX02

Der Lauf `20261215T105810Z-pr02-start-76e3b5e7aced` enthält genau die
sieben ausgewählten UI-Methoden. Vier bestanden. Der neue Fehlerstand
liegt bei allen drei anderen Methoden hinter den zuvor gescheiterten
Schritten. Der Export enthält keine erneute Prüfung von Suche oder Gruppen.

| Testklasse und Methode | Letzter bestätigter Zustand | Fehlerstelle in xcodebuild.log |
|---|---|---|
| `MovieNightEditUITests.testLargeTextAndNarrowPresentationKeepThePrimaryAndDiscardActionsReachable` | Breitenwahl, nächster Abend, Detail und Bearbeitung erreicht | Zeile 13233, `movieNight.edit.choose-movie` nicht bedienbar |
| `MovieNightSchedulingUITests.testLargeTypeNarrowConfirmationKeepsItsOnlyCommitActionReachable` | Breitenwahl erreicht | Zeile 14671, `shell.club.next-night` nicht bedienbar. Die Bestätigung wurde noch gar nicht geöffnet. |
| `AppShellRefreshHandoffUITests.testRetryDoesNotCloseOrSubmitAnEditorOpenedWhileReadIsRunning` | Freigabe, einzelnes Kommentarfeld und unveränderte Eingabe bestätigt | Zeile 11244, nach dem Schließversuch bleibt `rating.editor.close` acht Sekunden im Elementbaum |

Die drei Neustartmeldungen stehen in den Zeilen 11257, 13246 und 14684.
Die Diagnose meldet in Zeile 14694 den Prozessfehler 72, in Zeile 14695
fehlt ihr `simctl`. Der Export belegt weder drei App-Abstürze noch einen
bestimmten Grund für den nicht bestätigten Abschluss des Editors.

## Korrekturen und Zuordnung

### Filmabend

Beide Fälle verwenden im isolierten Club-Szenario `night-completion`
den `AppShellUITestNightPanel` aus `AppShellUITestFixtureRoot.swift`.
Das Panel enthält Bereitschaft, Breite, Aktualisierungszähler, Status
und echte Aktionen. Die bisherige Shell, das Profil, die Daten und die
große Schrift bleiben erhalten. Die Tests müssen weiterhin den Wechsel
auf 540 Punkte als Maximalbreite nachweisen.

Der alte Helfer berechnete einmalig 490,67 bis 791 Punkte und zog mit
gleicher Geschwindigkeit immer um 132,1 Punkte. Beim Bearbeiten brauchte
er 39 Gesten für die Club-Aktion, 39 für Bearbeiten und scheiterte nach
40 Gesten vor der Filmauswahl. Beim Festlegen scheiterte er nach 40
Gesten im Club. Das Log enthält keine Rahmen der damaligen Zielaktionen.

`MovieNightViewport` verbindet die vorhandenen Helfer
`ShellViewportGesture.visibleArea` und `NightActionScroll`. Die Tests
verwenden die jeweils aktive Fläche und bedienen die Filmliste über die
Liste mit Filter- oder Entfernen-Zeile. Maximal 40 Gesten je Ziel. Die
festen Aktionen Speichern und Festlegen bleiben außerhalb der Gesten.
Geprüft werden auch die Verwerfung und die Rückkehr aus der Bestätigung.
Automatisches Aktualisieren und Einreichen bleiben ausgeschlossen.

`NightActionScrollTests.testReversalAndStallChangeTheNextGestureWithoutChangingClubTravel`
prüft zusätzlich den gemeldeten Ausschnitt, eine synthetische Speichern-Leiste,
die Grenze von 44 Punkten sowie die Schrittverkürzung bei Richtungswechsel.
Die Geometrieprüfung deckt keine echte Bedienung ab.

### Geöffneter Bewertungseditor

`AppShellUITestStage` stellt das vorhandene Gate der Darstellung zur Verfügung.
`AppShellUITestPresentedRefreshButton` in `AppShellUITestRefresh.swift`
beobachtet es direkt. Das Signal `held` zeigt den angehaltenen Lesevorgang.
Erst nach Rückkehr aus `.settingsRetry` im gültigen Kontext kann
`succeeded/2/0` erscheinen. Das bedeutet Erfolg, zwei abgeschlossene
Domänendurchläufe und null aktive Filmlesevorgänge. `AppShellUITestControls`
lässt in diesem Fall zusätzliche Testknöpfe im Editor weg.

Der Test prüft Eindeutigkeit und Kommentar direkt nach Freigabe, dann
erneut nach Abschluss. Er tippt genau einmal auf den aktivierten,
bedienbaren Schließen-Knopf. Die Acht-Sekunden-Grenze bleibt erhalten.
Danach prüft er wie bisher den Zähler, keine abgegebene Bewertung,
höchstens einen parallelen Lesevorgang und den Kommentar nach erneutem
Öffnen. Bei einem weiteren Schließfehler meldet er unter `TMC-FIX03`
den Zustand von Taste, Tastatur, Entwurf, Editorfehler und Navigation.
Die zusätzliche Diagnose enthält keine Kommentare. Screenshot und
Elementbaum bleiben als lokale XCTest-Anhänge im Ergebnisbundle.

### Vier bereits erfolgreiche Kontrollen

- `AppShellRefreshRecoveryUITests.testSettingsRetryIsBusyUntilTheActualDomainReadCompletes`
- `MovieNightPersonalReminderUITests.testDeniedPermissionPreservesTheWishAndOffersSettingsWithoutPrompting`
- `MovieNightPersonalReminderUITests.testOrdinaryMemberCanSaveFromClubAndCheckTheWishInPlanning`
- `MovieNightPersonalReminderUITests.testStandaloneCalendarDetailAlsoLetsANonProposerChooseAReminder`

Diese vier Methoden bleiben unverändert in `start`. Der Kontrollfall
der Einstellungen benutzt ebenfalls die präsentierte Freigabetaste.

## Offene Prüfungen

FIX03 wurde lokal ohne Apple-Toolchain vorbereitet. Xcode-Build und
Simulatorergebnisse stehen aus. Den Paketstarter für FIX03 verwenden.
Zuerst `start`, danach `suche` und `gruppen` jeweils einzeln prüfen.
Die beiden Methoden von `NightActionScrollTests` bleiben im UI-Target.
Die übrigen offenen Fälle aus FIX02 bleiben separat zu prüfen.

Keine Änderungen an Produktivansichten, Speicherdaten, Empfehlungslogik,
Testplan, Buildkonfiguration, produktiven Abhängigkeiten oder Sprache.
Die Abnahmen bis FIX10 und die Messreihe aus Abschluss-PR 5 bleiben erhalten.
