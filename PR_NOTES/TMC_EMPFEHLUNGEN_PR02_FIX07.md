# TMC-Empfehlungen · PR 02 · FIX07 · 15.12.2026

## Befund auf FIX06

Die Drehung mit Tastatur und die vollständige Suche wurden als bestanden
gemeldet. Der Filmabendtest in `zwei` ist in Zeile 12048 des UI-Logs
erfolgreich. Die beiden verbleibenden Fehler führen zur Entwurfsablage.

| Quelle | Beobachtung |
|---|---|
| Unit · `20261215T153351Z-unit-ccaa562b5d14` | 2.407 von 2.408 Fällen bestanden. Nur `RatingDraftPersistenceTests.refreshGroupDirectoryAndCanonicalDraftSurviveSeparateStoreReads` scheitert. In Zeile 6794 des Logs ist die Sammlung aufgebaut, der kleingeschriebene Ordner wird als unsichtbar gemeldet. Zeile 6795 bestätigt den Start des Flush. Zeile 6796 nennt die abgewiesene Anlage der kleingeschriebenen Gruppen-UUID unter `groups`. |
| UI · `20261215T154106Z-pr02-zwei-b4845cda8ae1` | 1 von 2 bestanden. Bei `AppShellRefreshHandoffUITests.testRetryDoesNotCloseOrSubmitAnEditorOpenedWhileReadIsRunning` meldet die Dateigrenze bereits vor dem Schließen in Zeile 11237 `write/cocoa-516/posix-17`. In Zeilen 11289 und 11290 bleibt der Editor wegen des fehlgeschlagenen Flush geöffnet. |

Der Unit-Test und `AppShellUITestGroupDiscoveryReader.ownedID` verwenden
dieselbe UUID mit Großbuchstaben. Der Schlüssel in `RatingDraftKey` enthält
Kleinbuchstaben. Die beiden Fehlercodes bedeuten, dass der Name beim
Anlegen bereits belegt ist. Der Simulator behandelte die beiden
Schreibweisen bei der Existenzprüfung und der Anlage unterschiedlich.
Das getrennte Anlegen der Verzeichnisse in FIX06 hat die betroffene
Komponente identifiziert, löste aber diese Kollision noch nicht.

## Umsetzung

- `RatingDraftPathResolver` prüft die zwei vom Projekt erzeugten
  Schreibweisen für eine UUID. Eine vorhandene Sammlung mit
  großgeschriebenem Ordner behält ihren Namen. Bestehende kanonische
  Entwürfe bleiben lesbar. Die Regel für getrennte Bestände steht in
  `Contracts/RATING_CONTINUATION_CONTRACT.md`.
- `GroupScopedStorage.ratingDraftURL(in:key:)` baut den bisherigen
  Dateipfad unterhalb des gewählten Gruppenordners. Die bestehende
  Methode mit `root` bleibt als kanonischer Pfad verfügbar.
- `RatingDraftFileAccess.draftEntry(at:)` liefert gezielt den Dateityp,
  die Verzeichnisidentität und die Sichtbarkeit. Unlesbare Einträge
  bleiben Fehler. `RatingDraftPersistenceError` meldet bei zwei
  Entwurfsdateien einen Konflikt.
- `RatingDraftDiskStorage` verwendet dieselbe Auflösung bei Einzel- und
  Katalogreads, beim Flush und bei der Entfernung. Vor einer Mutation
  wird die URL neu ermittelt und für Vorabprüfung und Mutation
  beibehalten. Die Generationensperre bleibt erhalten.
- `AppShellUITestDraftCheckpoint` kennzeichnet einen Fehler beim Ermitteln
  des Ziels separat mit `path`. Die vorhandenen Phasen für Lesen,
  Schreiben, Kontrolllesen und Entfernen bleiben erhalten. Die UI-Fixture
  arbeitet weiter in derselben isolierten Wurzel wie die Filmdatei.
  Die neue Messung enthält weder Inhalte noch Dateipfade.

Es gibt keine Migration, keine Umbenennung und keine Verzeichnisinventur.
Willkürliche Mischformen eines extern angelegten UUID-Ordners werden
nicht gesucht. Nicht-UUID-Gruppennamen bleiben exakt. Für den Fall
mehrerer physisch getrennter Entwurfsdateien ist keine automatische
Zusammenführung vorgesehen. Eine inhaltliche Entscheidung über fremde
oder widersprüchliche Fassungen wäre außerhalb dieser Korrektur.

## Tests

Der bestehende Test in `RatingDraftPersistenceTests` prüft den physischen
Dateinamen unabhängig vom Resolver direkt unter dem vorher angelegten
Sammlungsordner. Die Gruppen-ID im JSON bleibt kanonisch. Ein neuer
Store liest über die kleingeschriebene UUID. Nach revisionsgebundener
Entfernung muss ein weiterer Store den fehlenden Entwurf bestätigen.
Die Filmdatei bleibt bei beiden Operationen unverändert.

| Neue Methode in RatingDraftPathResolverTests | Nachweis |
|---|---|
| `collectionCreatedBetweenLoadAndFlushIsRespected` | Erst nach dem Laden entsteht eine echte isolierte Sammlung. Der Flush verwendet diesen Ordner. |
| `catalogChecksBothSpellingsOncePerBatchAndLeavesLegacyNamesAlone` | Zwei Schlüssel einer UUID-Gruppe teilen die Verzeichnisprüfung. Lokal, „default“ und „Club-A“ werden unverändert behandelt. |
| `separateFoldersPreserveTheOnlyExistingFileForEachMember` | Die vorhandenen Dateien zweier Mitglieder liegen in verschiedenen Ordnern. Jede bleibt am eigenen Ort. |
| `twoSpellingsOfOneDirectoryAreNotTwoCopies` | Ein einziger physischer Ordner und die sichtbare Schreibweise reichen aus. |
| `missingDirectoryIdentifiersDoNotProveTwoPathsAreAliases` | Zwei fehlende Identitätsnachweise begründen keine Gleichheit. |
| `conflictingCopiesBlockReadingWritingAndRemoval` | Der Konflikt blockiert die Inhaltswahl, das Überschreiben und die Entfernung. |

## Offener Nachweis

`unit` führt auch die bisherigen Fälle für beschädigte Dateien,
fehlgeschlagene Schreibvorgänge, Katalog, Generationen und Sync aus.
Der neue Modus `editor` beschränkt die UI-Probe auf die fehlgeschlagene
Methode. Die Auswahl `zwei` enthält diese und den erfolgreichen
Filmabendtest. Der UI-Test behält die acht Sekunden beim Schließen,
die verifizierte Datei, den identischen Kommentar nach Wiederöffnung
und null Abgaben bei. Die bisherigen Gesamtläufe bleiben gesondert
offen. Native Ergebnisse zu FIX07 stehen noch aus.
