# TMC-Empfehlungen · PR 02 · FIX06 · 15.12.2026

## Ausgangslage auf FIX05

Der Unit-Lauf `20261215T135806Z-unit-06df7909e543` hat 2.406 Testfälle.
Von diesen bestanden 2.405. Die Fehlerliste, der Testbaum und Zeile
14103 im Buildlog nennen denselben einzelnen Fehler. Die zusätzlich
ausgewiesenen Parameterläufe sind in der Hauptzählung bereits enthalten.

`RatingDraftPersistenceTests.refreshGroupDirectoryAndCanonicalDraftSurviveSeparateStoreReads`
meldet beim Speichern von `groups` den Cocoa-Fehler 512 mit POSIX-Code 20
(ENOTDIR). Die Gruppen-UUID enthält Großbuchstaben. Der Schlüssel des
Entwurfs kennt dieselbe UUID in Kleinschreibung. Die sieben weiteren
Methoden dieser Suite bestanden, einschließlich der beiden Prüfungen
für einen Schreibfehler und für abweichende gelesene Bytes.

Der Fehler verweist auf die Methodensignatur. Im alten Test gab es zwei
rekursive Verzeichnisanlagen, eine beim Aufbau der Sammlung und eine
vor dem atomaren Schreiben des Entwurfs. Der Logeintrag grenzt die
betroffene Operation und die Rolle der Schreibweise nicht weiter ein.
Ein Defekt produktiver Benutzerdaten lässt sich daraus nicht ableiten.

## Entwurf neben der Sammlung

- `AtomicRatingDraftFileAccess` ermittelt beim Schreiben den nächsten
  vorhandenen Vorfahren und legt nur die fehlenden Verzeichnisse einzeln
  an. Bereits vorhandene Ordner bleiben bestehen. Eine blockierende
  Datei oder ein anderer Schreibfehler bleibt ein Fehler.
- `GroupScopedStorage.ratingDraftURL`, `RatingDraftKey` und das Schema
  bleiben gleich. Die beiden Schreibweisen können je nach Dateisystem
  auf denselben Ordner zeigen. Es gibt keine Suche nach ähnlich benannten
  Gruppen und keine Verschiebung zwischen getrennten Verzeichnissen.
- Die serielle Queue in `RatingDraftDiskStorage` behält ihre Kontrolle
  vor dem Überschreiben und Löschen. Ein Fehler lässt den Entwurf in
  `RatingDraftStore` für einen ausdrücklichen erneuten Versuch stehen.
- Der isolierte Wiederholungsfall von `AppShellUITestFixture` verwendet
  wieder die Wurzel der lokalen Filmsammlung. Der Prüfzugriff kontrolliert
  weiterhin die tatsächlichen Bytes auf dem Datenträger. Alle Sperren
  und Prüfungen des UI-Tests bleiben bestehen.

| Prüfung | Erwartung auf FIX06 |
|---|---|
| `RatingDraftPersistenceTests.refreshGroupDirectoryAndCanonicalDraftSurviveSeparateStoreReads` | Getrennt aufgebaute Sammlung, Lesen ohne Anlage, kanonischer Schlüssel, direkt decodierbare Datei, zweiter Store, revisionsgebundenes Löschen. Die Sammlung bleibt nach beiden Schreiboperationen bytegleich. |
| `RatingDraftDirectoryTests.fileInPlaceOfGroupsSurvivesFailedCheckpointAndRetryKeepsDraft` | Eine Datei blockiert den Pfad nach dem Laden. Der Fehler ist sichtbar. Testmarker und Eingabe bleiben erhalten. Nur der Test entfernt den Marker. Nach erneutem Flush kann ein neuer Store den Entwurf lesen. |
| `RatingDraftDirectoryTests.writesReuseExistingDraftDirectoryAndPreserveSiblingBytes` | Eine anfangs fehlende Testwurzel entsteht erst beim Schreiben. Zwei Mitglieder speichern zum selben Film. Die Datei des ersten bleibt bytegleich. |
| `AppShellRefreshHandoffUITests.testRetryDoesNotCloseOrSubmitAnEditorOpenedWhileReadIsRunning` | Über `zwei` den geöffneten Editor bei der zweiten Aktualisierung prüfen. Derselbe Kommentar nach Wiederöffnung, bestätigte Bytes, keine Abgabe. |

## Querformat bei aktiver Suche

Der Lauf `20261215T140810Z-pr02-suche-d8f6606ca020` enthält alle 13
erwarteten Methoden. Zwölf bestanden. Zeile 12725 bestätigt den
vollständigen Offlineweg über Person, Trailer, Land und Anbieter.
Im zusätzlichen Log steht die Laufkennung der Gruppenprobe. Es endet
während des Builds. Das separate Ergebnisbundle enthält nur Verzeichnisse
und eine leere Protokolldatei. Für die kurze Suchprobe liegt damit die
Rückmeldung von Marc vor. Der vollständige Suchlauf liefert die Messung.

`AppShellLayoutInteractionUITests.testDiscoveryKeyboardRotationAndTabRoundTripsPreserveSearchWithoutCoveringItsField`
scheitert in Zeile 11095. Zeile 11058 zeigt im 874 × 402 Punkte großen
Fenster die Navigationsunterkante 104 und die Kopfoberkante 99.
Die Überlappung beträgt fünf Punkte gegenüber 35 auf FIX04. Mit zwei
Punkten Toleranz prüft XCTest 101 gegen 104. Das Suchfeld selbst liegt
bei 166 bis 188 und die Tastatur beginnt bei 238.

Im Entdecken-Stack in `AppShellView+Tabs.swift` nimmt die gesamte
Suchansicht die verfügbare Höhe vor dem oberen Inset an. Die untere
Tastaturausnahme umfasst auch den Navigationshost. Die Ergebnisliste
behält ihre eigene Reserve. Der Test protokolliert jetzt zusätzlich
Suchkopf und Tabbar. Die Testleiste, der Abstand zum Kopf, die
Tastaturprüfung und die Prüfung auf ein erreichbares Feld bleiben gleich.

## Stand der Abnahme

`gruppenprobe` und die zehn Fälle von `gruppen` wurden als erfolgreich
gemeldet. Der Gruppenbildschirm bleibt auf FIX05. Die 254 UI-Methoden
bleiben im Bestand. Die neue Auswahl `drehung` führt genau den offenen
Rotationsfall aus. Der vollständige Nachweis für die Suche bleibt
`suche` mit 13 Methoden.

Auf FIX06 sind `unit`, `drehung`, `zwei` und `suche` noch nativ zu
bestätigen. Der frühere Gesamtlauf bleibt getrennt. Es wurden weder
Produktivzugriffe freigegeben noch Testplan, Schema, Scheme, Signing,
Deployment oder Sprache geändert. Siehe Prüfprotokoll der Lieferung.
