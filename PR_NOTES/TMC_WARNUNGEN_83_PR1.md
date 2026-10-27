# TMC-WARNUNGEN-83 – PR 1/2

Stand: 27.10.2026. Domain-Isolation und Codable-Grenzen präzisieren.

## Integration

1. Im unveränderten Ausgangsstand einen frischen nativen Diagnosebefund sichern,
   sofern der Vergleich noch nicht vorliegt. Maßstab sind Meldung und
   Ursprungsdatei, nicht allein die Warnungszahl oder Zeilennummer.
2. ZIP entpacken und seinen Inhalt in den Projektordner kopieren, in dem
   `filmfreaks.xcodeproj`, `filmfreaks`, `filmfreaksTests` und die Kontextdateien
   liegen. Vorhandene Dateien ersetzen; Ordner zusammenführen, nicht ersetzen.
   Die beiden neuen Dateien unter `filmfreaksTests/MovieNights/DomainIsolation`
   müssen ebenfalls übernommen werden.
3. Das vorhandene `filmfreaks`-Scheme und den Testplan `TMC-Deutsch` verwenden.
   Der Testordner wird bereits über eine PBXFileSystemSynchronizedRootGroup
   eingebunden; keine manuelle Projektdateiänderung ist erforderlich.

Keine Daten-, CloudKit- oder Konfigurationsaktion gehört zur Integration.
Ein Quellrollback besteht aus dem Wiederherstellen der zwölf Produktionsdateien
und der zwei Kontextdateien sowie dem Entfernen dieser Notiz und der zwei neuen
Testdateien. Es ist keine Datenrückmigration erforderlich.

## Commit-Message

`fix(movie-nights): make pure domain extensions nonisolated`

## Änderungen

In Produktionscode sind ausschließlich 13 Extension-Deklarationen in zwölf
Dateien um `nonisolated` ergänzt. Alle folgenden Pfade beginnen unter
`filmfreaks/MovieNights/`:

| Datei | Extension |
| --- | --- |
| `Revision/MovieNightTermIdentity.swift` | `MovieNightEvent` |
| `Scheduling/MovieNightSchedulingState.swift` | `MovieNightEvent` |
| `Revision/MovieNightResponse+Context.swift` | `MovieNightResponse` |
| `Editing/MovieNightActivityEvent+Coding.swift` | `MovieNightActivityEvent` |
| `Editing/MovieNightActivityEvent+Editing.swift` | `MovieNightActivityEvent` |
| `Revision/MovieNightCloudDirtyJournalEntry+Decoding.swift` | `MovieNightCloudDirtyJournalEntry` |
| `Polls/MovieNightPoll.swift` | `MovieNightPoll` (Codec) |
| `Polls/MovieNightPollBallot.swift` | `MovieNightPollBallot` (Codec) |
| `Polls/MovieNightPollCommand.swift` | `MovieNightPoll` |
| `PollFinalization/MovieNightFilmPollDecision.swift` | `MovieNightFilmPollApplication` (Codec) |
| `PollFinalization/MovieNightPollFinalizationPlan+Film.swift` | `MovieNightPollFinalizationPlan` |
| `PollFinalization/MovieNightPollFinalizationDecoding.swift` | `MovieNightPollFinalizationPlan` und `MovieNightPollFinalizationRecord` (Codecs) |

Die Domain-Typen und erreichbaren reinen Helper sind bereits ausdrücklich
`nonisolated`. Private `CodingKeys` und `knownKeys` sind durch die expliziten
Extensions berücksichtigt. Zusätzliche Helperänderungen waren nicht nötig.
Alle Methoden-, Validator-, Encoder- und Decoderkörper bleiben bytegleich.
Insbesondere bleiben CodingKeys, Defaults, Versionen, gespeicherte Werte,
unbekannte Inhalte, Schreibsperren und sämtliche Fachprüfungen erhalten.

Zwei kleine neue Testdateien trennen unveränderliche In-Memory-Fixtures von
`MovieNightDomainIsolationTests`. Dessen Test
`codecsAndPureRulesRunSynchronouslyOnAnIndependentActor` ruft einen eigenen
Actor auf. Dessen `verify()` und generisches `roundTrip<Value: Codable & Equatable>`
sind synchron; Encoder und Decoder entstehen lokal innerhalb des Actors.
`assertIsolated()` prüft den tatsächlichen Actor-Kontext. Die MainActor-isolierte
Testhülle führt die Fachaufrufe selbst nicht aus.

Acht vollständige Wert-Roundtrips prüfen:

- `MovieNightFilmPollApplication`
- `MovieNightPollFinalizationPlan` als Datum- und Filmplan
- `MovieNightPollFinalizationRecord` mit Claim und ausstehender Filmzulassung
- `MovieNightPoll` mit verschachteltem Claimplan
- `MovieNightPollBallot`
- `MovieNightActivityEvent` mit Änderungsdetails
- `MovieNightCloudDirtyJournalEntry` mit Filmübernahmeplan

Reine Termin-/Antwort-/Scheduling-/Aktivitätsprüfungen, Filmzulassung,
Zielbaseline, Übernahme, Operationsnachweis, Idempotenz und Poll-Baselineprüfung
laufen ebenfalls direkt im Test-Actor. Die Fixtures verwenden vorhandene
`PollTestSupport`-/`FilmPollModelSupport`-Helfer mit festen Zeitpunkten.
Keine Stores, Dateien, Defaults, Live-Dienste oder Prozess-/Spracheinstellungen
werden verwendet oder verändert. Bestehende Tests bleiben vollständig erhalten.

`PROJECT_CONTEXT.md` und `ARCHITECTURE_NOTES.md` enthalten knappe Ergänzungen
zu dieser neuen Serie. Fachverträge und alle bisherigen Abschnitte bleiben
erhalten. Callbacks, Task-Captures und Rückgabewerte gehören weiterhin zu PR 2.

## Ausgeführte Prüfungen

- Das beigefügte Archiv vollständig extrahiert: 2.672 Archiveinträge,
  2.546 Dateien. Die Inhaltsprüfung fand kein weiteres eingebettetes Archiv.
- SHA-256-Ausgangsinventar aller Originaldateien vor den Änderungen erfasst.
- Alle zwölf Produktionsdateien exakt gegen ihren Originalinhalt verglichen:
  Entfernen allein der 13 hinzugefügten `nonisolated`-Präfixe stellt die
  Originalbytes vollständig wieder her. Keine Körper-/Formatänderung.
- Swift-Syntaxprüfung mit Tree-sitter 0.26.0 und Swift-Grammatik 0.7.4 für
  sämtliche zwölf Produktionsdateien und beide neuen Testdateien bestanden:
  keine ERROR- oder fehlenden Syntaxknoten. Das ist keine Swift-Typprüfung.
- Neue Fixture-Aufrufe, Validatorbedingungen, vollständige Wertvergleiche und
  Actor-Grenze anhand des aktuellen Codes unabhängig gegengeprüft.
- Alle bestehenden Tests, Fachverträge und sämtliche Projekt-, Scheme-,
  Testplan-, Sprach-, Deployment-, Signing-, Entitlement- und Concurrencydateien
  per Hashvergleich unverändert. Keine neuen Isolation-Ausnahmen, Tasks oder Hops.
- Lieferumfang und ZIP-Inhalte gegen die tatsächlichen neuen/geänderten Dateien
  abgeglichen; vollständige Dateien mit ursprünglichen relativen Pfaden.

## Offene native Abnahme

Diese Umgebung ist Linux ohne Swift, swiftc, Xcode und Simulator. Es wurden
keine nativen Builds, Swift-Typprüfungen oder Testläufe ausgeführt. Die grüne
2.100+-Suite ist der Nutzerbefund des Ausgangsstands, kein hier bestätigtes
Ergebnis nach diesem Patch. Die ursprünglichen 83 Meldungen, davon 67 für
diesen PR und etwa 16 für PR 2, sind Auftragsgrundlage. Das tatsächliche
Verschwinden der zugeordneten 53 Zugriffs- und 14 Codable-Diagnosen, die
Restzahl sowie das Ausbleiben neuer Warnungen müssen native Builds bestätigen.

Kurze konkrete Abnahmeliste:

1. App Debug und Release sowie die Testtargets bauen (Build for Testing).
   Scheme, Testplan und sämtliche Concurrencyeinstellungen beibehalten.
   Warnungen anhand Meldung und Ursprungsdatei mit dem Ausgangsbefund vergleichen.
2. `MovieNightDomainIsolationTests` ausführen. Der Actor-Aufruf muss ohne
   Isolationdiagnosen kompilieren und alle Wert-/Fachprüfungen müssen bestehen.
3. Die vorhandenen Gruppen `MovieNights/Planning`, `Scheduling`, `Editing`,
   `Polls`, `FilmPolls`, `PollFinalization` und `FilmFinalization` ausführen.
   Besonders beachten: PollCodec-/SnapshotCompatibility-/Journal-/Queue- und
   Recoverytests, EditConflict, FilmPollFinalizationCompatibility sowie
   FilmPollApplication-/Reapplication-Persistence und FilmPollFinalizationJournal.
   Auch die vorhandenen MovieNight-Completion-Persistenz-/Journaltests und
   `filmfreaksTests/Persistence` ausführen. Assertions unverändert lassen.
4. Anschließend die vollständige vorhandene Suite einschließlich UI-Tests mit
   dem bestehenden Scheme/Testplan ausführen. Keine Sleeps, Timeouts oder
   Parallelisierung verändern, um Fehler zu umgehen.
5. Kurzer App-Smoke: Abend verschieben und erneut beantworten, bewusst
   festlegen, Filmabstimmung übernehmen; danach Film, Termin, Notiz,
   Teilnahmeantworten und Festlegung kontrollieren. Offline/Neustart darf eine
   bereits bestätigte Übernahme nicht erneut anwenden.

## Umfang und Abweichungen

Keine Abweichung am vorgesehenen Produktionsumfang: genau 13 Deklarationen
in zwölf Dateien. Keine Migration, kein CloudKit-Schema-/Rechtewechsel und
kein fachlicher Umbau. Zusätzlich geliefert werden zwei neue Testdateien,
zwei ergänzte Kontextdateien und diese Notiz, insgesamt 17 Dateien.
Die einzige Validierungsgrenze ist die fehlende native Apple-Toolchain;
bestätigte Warnungsfreiheit und eine grüne Suite werden nicht behauptet.
