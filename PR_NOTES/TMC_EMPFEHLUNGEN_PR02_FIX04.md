# TMC-Empfehlungen · PR 02 · FIX04 · 15.12.2026

## Was der Simulator auf FIX03 gezeigt hat

Der Export `20261215T113440Z-pr02-start-24f1b0181430` enthält dieselben sieben
Methoden wie der vorherige Lauf. Fünf bestanden, zwei scheiterten.
Die Freigabe in den Einstellungen und die drei Erinnerungswege blieben
erfolgreich. Neu hinzugekommen ist der erfolgreiche Großschriftfall
`MovieNightSchedulingUITests.testLargeTypeNarrowConfirmationKeepsItsOnlyCommitActionReachable`
in Zeile 14209 des Logs.

### Filmabend bearbeiten

`MovieNightEditUITests.testLargeTextAndNarrowPresentationKeepThePrimaryAndDiscardActionsReachable`
erreichte die Club-Aktion und die Bearbeitung nach jeweils acht Gesten
(Zeilen 11826 und 12038). Im Bearbeitungsformular zeigt das Log einen
Ausschnitt von 402,67 bis 713 Punkten. Die Oberkante der Filmauswahl
bewegte sich von 2039 auf 1806,67 Punkte. Die folgenden 39 Gesten veränderten
diesen Wert nicht mehr. Die Gesten liegen zwischen Zeilen 12069 und 13074.
Der Export enthält keinen Beleg dafür, welches einzelne Feld sie verarbeitete.

Im Formular stehen vor der Filmauswahl Bedienelemente für Datum und Zeit.
`MovieNightFormGesture` in `MovieNightViewport.swift` verwendet ausschließlich
bei `.edit` den rechten Rand des vorhandenen 16-Punkte-Abstands. Bei
Stillstand wechselt der Abstand von 12 auf 8 und 14 Punkte und der
Startpunkt verschiebt sich. Die Bewegung bleibt langsam und auf 40
Gesten je Ziel begrenzt. Gemessen wird vor jeder Geste. Die große Schrift,
die Breitenwahl, die Prüfung der 44 Punkte und das echte Entfernen des
Films bleiben erhalten. Vor der Prüfung von Speichern und Verwerfen muss
die Navigation zurück im Bearbeitungsformular sein.

Die Ergänzung in
`NightActionScrollTests.testReversalAndStallChangeTheNextGestureWithoutChangingClubTravel`
rechnet die protokollierten Rahmen einschließlich eines Stillstands nach.
Sie prüft die Randpositionen 390, 394 und 388 im 402-Punkte-Fenster,
die Endpunkte, die Rückkehr zur normalen Spur und die verkürzte Gegenbewegung.

### Entwurf beim erneuten Lesen

`AppShellRefreshHandoffUITests.testRetryDoesNotCloseOrSubmitAnEditorOpenedWhileReadIsRunning`
bestätigte `succeeded/2/0` in Zeile 11215. Damit war die Wiederholung
vor dem Schließversuch in Zeile 11223 abgeschlossen. Der Kommentar
stimmte weiterhin. Die Zeilen 11270 und 11271 melden nach acht Sekunden
einen aktiven, bedienbaren Schließen-Knopf, einen Entwurf, eine Tastatur
und einen Editorfehler. Es gab keinen sichtbaren Knopf zur Wiederholung
der Navigation. Ein zu früh gestarteter Schließversuch erklärt diesen
Lauf nicht.

`MovieRatingSaveBar` zeigt `rating.editor.error` bei einem Fehler des
Editors an. Der bisherige Export enthielt nur den Wahrheitswert.
`MovieRatingsSheetView` darf nach gescheiterter Sicherung offen bleiben.
Die Fehlerart und der genaue Grund des ursprünglichen Laufes sind offen.

`AppShellUITestFixture` gibt nur dem gezielten, isolierten Online-Test
eine Entwurfsablage unter `RefreshDrafts` in derselben Sitzung. So lässt
sich der Einfluss bereits angelegter Gruppenverzeichnisse getrennt prüfen.
Der Gruppenleser verwendet eine großgeschriebene UUID. Der Entwurfsschlüssel
verwendet deren kanonische Kleinschreibung. Ob die Verzeichnisse auf dem
Simulator kollidieren, ist eine Hypothese. Produktive Schlüssel und
Dateipfade bleiben unberührt.

`AppShellUITestDraftCheckpoint` vergleicht nach jedem echten atomaren
Schreiben die gespeicherten Bytes mit der Eingabe. Über
`AppShellUITestRefreshGate` und die dargestellte Freigabe in
`AppShellUITestRefresh.swift` sieht XCTest den Status. Das Log enthält
unter `TMC-FIX04` vor dem Schließen und bei einem erneuten Fehler
folgende Angaben.

| Befund | Bedeutung |
|---|---|
| `pending` | Noch kein bestätigtes Schreiben |
| `verified` | Die geschriebenen Bytes wurden identisch zurückgelesen |
| `read`, `write`, `verify`, `remove` | Fehlgeschlagene Dateioperation jeweils mit numerischem Code und gegebenenfalls einem zugrundeliegenden Code |
| `Editor=load`, `stage`, `flush`, `other` oder `none` | Art der sichtbaren Editorfehlermeldung anhand bekannter Präfixe |

Der Beobachter reicht Fehler weiter. Der Test tippt nur einmal auf
Schließen und behält die acht Sekunden bei. Nach erneutem Öffnen müssen
derselbe Kommentar, eine verifizierte Datei und ein fehlerfreier Editor
vorliegen. Es darf keine abgegebene Bewertung geben.

## Zusätzliche Unit-Nachweise

Drei Methoden ergänzen `RatingDraftPersistenceTests` im Debug-Build.

| Methode | Fachliche Prüfung |
|---|---|
| `refreshGroupDirectoryAndCanonicalDraftSurviveSeparateStoreReads` | Gemeinsames Verzeichnis mit ursprünglicher UUID-Schreibweise und vorhandener Filmdatei, kanonischer Schlüssel, unabhängiger Store liest den Entwurf, Filmdatei bleibt unverändert |
| `refreshCheckpointRequiresReadbackAndPropagatesWriteFailure` | Gezielter Schreibfehler bleibt sichtbar, ausstehender Entwurf bleibt erhalten, explizite spätere Sicherung und erneutes Lesen durch einen neuen Store |
| `refreshCheckpointRejectsDifferentBytesAfterApparentWriteSuccess` | Ein Testzugriff verändert ein Byte am Dateiende. Ein nominell erfolgreicher Schreibaufruf reicht für die Bestätigung nicht aus. |

## Weiterer Nachweis

Der Starter im Paket FIX04 bietet `zwei` als Vorprobe und `geometrie`
für die beiden Rechentests. Die bisherigen Auswahlen bleiben erhalten.
`start` umfasst weiterhin genau sieben Methoden. Die gemeinsame Ablage
auch mit dem getrennten Unit-Lauf prüfen. `suche` und `gruppen` stehen
weiterhin aus. Für FIX04 wurde in der Lieferumgebung kein nativer
App-Test ausgeführt. Die Prüfschritte auf dem Mac stehen in
`PRUEFPROTOKOLL.md`. Die App im Normalbetrieb, alle Produktionsdienste,
die Messmatrix und die übrigen Abnahmen bleiben unverändert.
