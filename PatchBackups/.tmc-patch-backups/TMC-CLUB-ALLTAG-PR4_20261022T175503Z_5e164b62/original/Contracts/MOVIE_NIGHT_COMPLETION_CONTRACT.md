# Filmabendabschluss: Modell, bestätigter Commit und Cloudkonflikt

Verbindlich ab TMC-CLUB-ALLTAG-PR 3/8. Ergänzt `MOVIE_NIGHT_LIFECYCLE_CONTRACT.md`;
`WATCHED_DATE_CONTRACT.md`, Runtime-, Discovery-, Refresh-, Rating-, Entwurfs-,
Checkpoint- und übrige Queueverträge gelten weiter. PR 3 liefert ausschließlich
Datengrundlage und lesende Projektionen. Die öffentliche Abschlussaktion folgt
erst in PR 5 nach den Vorarbeiten aus PR 4.

## Datenmodell und Identität

`MovieNightEvent.Status` behält genau `open`, `scheduled`, `cancelled` mit denselben
Raw-Values und bisherigen Beschriftungen/Symbolen für alte Events. Es gibt keinen
neuen Statuswert und keine Migration vorhandener Sichtungsdaten.

Das optionale Eventfeld `completionPayload` enthält einen **String mit JSON**.
Der String wird unabhängig vom äußeren Snapshot-/Journal-Datumsdecoder gelesen.
Sein Schema v1 ist:

| JSON-Feld | Typ / Bedeutung |
|---|---|
| `schemaVersion` | Integer, genau 1 |
| `completionID` | Stabile UUID des ausdrücklich bestätigten Auftrags |
| `eventID` | UUID desselben Events |
| `groupID` | Exakte Gruppen-ID desselben Events; keine Namensauflösung |
| `completedAt` | Endliche Unixsekunden als Zahl, Zeitpunkt der Bestätigung |
| `actorUserID` | UUID des bestätigenden aktuellen Mitglieds |
| `watchedDate` | Endliche Unixsekunden als Zahl, bewusst gewähltes tatsächliches Sichtungsdatum |
| `actualMovie` | Optionaler `MovieNightMovieRef`, einschließlich stabiler `movieId` |
| `location` | Optionaler String |

Die beiden Zeitwerte werden intern als stabile Unixsekunden bewahrt; ein Wechsel
zwischen Foundation-Referenzdatum und Unixdarstellung macht einen wiederholten
Auftrag mit Sekundenbruchteilen nicht versehentlich zu einem anderen Abschluss.

Ein Abschluss ohne Film und ohne Ort ist gültig. Vorschlagsfilm und tatsächlicher
Film sind getrennt. Der tatsächliche Film wird nicht aus einem Titel erraten.
`watchedDate` muss vom Auftrag geliefert werden; weder Öffnen noch Terminbeginn
setzen es. In PR 3 wird dieser Wert **nicht** in irgendeinen `Movie` zurückgeschrieben.

Die gültige Abschlussphase ist Abgeschlossen, unabhängig von einem späteren
gewöhnlichen Status-, Termin-, Notiz- oder Antwortupdate. Derselbe vollständige
Auftrag ist idempotent. Eine andere UUID oder ein anderer fachlicher Inhalt mit
derselben UUID ist ein Konflikt. Dieser PR enthält kein Bearbeiten, Wiederöffnen
oder Entfernen eines Abschlusses; die bisherige Eventlöschung weist betroffene
Events ausdrücklich ab.

## Rückwärtskompatibilität und Quarantäne

Fehlendes `completionPayload` bedeutet: Der Produzent kennt keinen Abschluss.
Alte Snapshotversionen 1–3 und alte Journalpayloads bleiben lesbar. Die äußere
Snapshotversion bleibt 3; die Erweiterungen sind additive optionale Felder.

Unbekannte Versionen, beschädigtes inneres JSON, fremde Event-/Gruppenidentitäten
und falsch typisierte Abschlussfelder lassen das umgebende Event und andere
Events bestehen. Ein String bleibt exakt als Originalstring erhalten. Falsch
typisierte JSON-Werte werden als originale JSON-Werte gekapselt weitergeschrieben.
Explizites JSON-`null` ist ein vorhandener unlesbarer Wert, keine Löschanweisung.
Der lesbare Fehler steht über `completionIssue`, die Fachphase über `phaseTitle`
zur Verfügung. Solche Felder können nicht durch einen neuen Abschluss ersetzt werden.

Ein beschädigter äußerer Snapshot oder ein Leseproblem ist dagegen ein echter
Fehler. `loadConfirmed()` wirft. Storestart veröffentlicht dann keinen erfolgreich
geladenen leeren Bestand; `localPersistenceError` erklärt das Problem. Home zeigt
diesen Zustand. Ein nur fehlendes File ist ein gültiger neuer leerer Bestand.
Die alte `load()`-Fallback-API bleibt kompatibel, wird von Storestart und
Abschlussbestätigung jedoch nicht als erfolgreicher Read verwendet.

## Bestätigte lokale Schreibgrenze

`MovieNightLocalPersistence` bleibt der eine vorhandene Actor und Dateibesitzer.
`MovieNightFileAccess` injiziert synchrone fehlerliefernde Read-/Writeoperationen.
Der Livewriter verwendet weiterhin atomaren Dateiersatz. Read, Prüfung, Merge,
Write und Bytevergleich beim Read-back laufen in einem nicht reentranten Actorturn.

`commitCompletion` liest den tatsächlichen Bestand strikt, prüft das ursprüngliche
Event, seinen Auftrag und gegebenenfalls den identischen bestehenden Abschluss,
schreibt den neuen Fakt samt Wiederanlaufmarker und bestätigt erst nach erfolgreichem
Write und Bytevergleich. Ein Schreibfehler oder fehlender Read-back ist kein
Erfolg. Eine spätere Wiederholung darf den inzwischen tatsächlich gespeicherten
identischen Fakt durch einen erneuten strikten Read bestätigen.
Der ursprüngliche Eventvergleich verwendet genau die kanonische Darstellung des
bestehenden Snapshot-Codecs, keine tolerante Zeitheuristik.

Normale Snapshots laufen über denselben Actor und `commitSnapshot`. Sie übernehmen
jeden bereits gespeicherten Abschluss unverändert, auch wenn sie vor der Annahme
erfasst wurden oder dessen Event auslassen. Zwei verschiedene vorhandene Fakten
brechen den Commit ab. Bei vorhandenem gespeichertem Abschluss werden die
gewöhnlichen Eventfelder als vollständige Revision nach `updatedAt` ausgewählt:
Der höhere Zeitstempel gewinnt, bei Gleichheit bleibt die gespeicherte Revision.
Das originale gespeicherte Abschlussfeld wird dabei exakt erhalten. Ein alter
Snapshot darf weder nur den Zeitstempel zurücksetzen noch alte Notizen, Termine
oder Statusfelder in eine neuere Revision mischen. Neuere gewöhnliche Änderungen
ohne Abschlussfeld bleiben zulässig; ein ausgelassenes abgeschlossenes Event
wird vollständig aus dem gespeicherten Bestand übernommen. Events ohne
gespeicherten Abschluss behalten ihre bisherige normale Schreibsemantik.
Ein fehlerhaftes bestehendes File wird nicht durch einen
leeren oder vermeintlich reparierten Snapshot ersetzt. Die Store-Taskkette stellt
zusätzlich die Reihenfolge vor und nach einem Abschluss sicher. Das bisherige
best-effort `save()` und `flushPendingPersistence()` liefern keine Abschlussbestätigung.

Der Snapshot enthält ergänzend `pendingCompletionIDs: [String: UUID]`. Der Schlüssel
ist exakt `groupID + "/" + eventID.uuidString`, der Wert die `completionID`. Diese
Marker schließen die Absturz-/Fehlerlücke zwischen Snapshotcommit und Dirty-Journal.
Sie bilden keine zweite Transportqueue. Nur `acknowledgeCompletion` darf einen
passenden Marker entfernen. Normale ältere Snapshots können ihn weder entfernen
noch nach einem ACK erneut herstellen.

## Ursprüngliche Rechte und Veröffentlichung

`MovieNightCompletionSession` verwendet ausschließlich übergebene bestehende
Movie-, User- und MovieNight-Stores. Sie besitzt keine Domaininstanzen oder
Refresharbeit. Ein Auftrag enthält Request-ID, vollständigen ursprünglichen
`MovieRatingWriteContext` samt `activationID`, Profilaktivierung, Actor-UUID,
ursprüngliches vollständiges Event und die Storeaktivierungsrevision.

Die Session beobachtet Gruppen-/Profilauswahl und Mitgliedsidentitäten synchron.
Ein Wechsel entwertet ihre Rechte dauerhaft, auch bei A → B → A und identischen
Anzeigenamen. Änderungen am ursprünglichen Event entwerten dessen Permit; ein
identischer bereits angenommener Abschluss bleibt wiederholbar. Die Session
verlangt eine konkrete exakte Eventgruppe; `nil` ist kein Alias für `default`.

Ein lockgeschütztes `MovieNightCompletionPermit` linearisiert synchrone Entwertung
mit der eigentlichen lokalen IO-Grenze. Vor der Arbeit, nach der vorangehenden
Snapshotaufgabe und nach dem IO-Await werden die ursprünglichen Rechte erneut
geprüft. Aus einer entwerteten Session entstehen weder späte Veröffentlichung
noch Erfolgsmeldung. Ein bereits vor der Entwertung linearisiert angenommener
Fakt bleibt auf Disk erhalten. Der vorhandene kontextgeschützte zentrale Refresh
kann ihn später lesend übernehmen und seine Queue reparieren; er erteilt der
alten Session keine neuen Rechte.

`MovieNightCompletionReceipt` unterscheidet lokal bestätigt / ohne Cloudwriter,
lokal bestätigt / queued und lokal bestätigt / Journalretry erforderlich. Keiner
dieser Werte behauptet einen Cloud-ACK oder einen Filmwrite.

## Dirty-Journal, Retry, ACK und Merge

Der vorhandene Eventjournalpayload transportiert das optionale Feld ohne neue
Recordtypen oder neue Journalversion. Eventreads/-writes und dessen ACK-Entfernung
haben fehlerliefernde Grenzen. Ein unlesbares Journal wird vor einer Änderung
nicht als leer behandelt. Ein späteres gewöhnliches Eventupdate ohne Abschluss
kann einen journalisierten Abschluss nicht entfernen. Unterschiedliche vorhandene
Fakten sind ein Konflikt; der bisherige Eintrag bleibt bestehen.
Auch im Eventjournal und bei der Wiederaufnahme eines bestätigten Diskabschlusses
gilt die vollständige gewöhnliche Revisionsauswahl nach `updatedAt` mit Vorrang
der gespeicherten Revision bei Gleichheit. Die Konfliktprüfung vorhandener
Abschlüsse erfolgt davor, unabhängig vom Zeitstempel der konkurrierenden Version.

Eventgruppe und angegebene Journal-/Queuegruppe müssen exakt übereinstimmen.
Ein `groupId`-Parameter darf keine Eventidentität umdeuten. Der bestätigte
Journalwrite wirft bei einer Abweichung `invalidPayload`; vorhandene Einträge,
Tokens und andere Gruppen bleiben unverändert. Die kompatible best-effort API
meldet den Fehler über `lastFailure`, sie liefert keine Persistenzbestätigung.
Der Queueeinstieg lehnt falsch geroutete Events ab. Gruppenfixtures müssen daher
die tatsächliche Gruppe im Event selbst setzen; ein gemeinsamer Anzeigename
oder dieselbe Event-UUID ist kein Ersatz für diese Identität.

Der vorhandene `MovieNightCloudSyncCoordinator` behält Debounce, Batches, Routing,
Retry, Tokens und die Queues der anderen Recordtypen. Die injizierbare
`MovieNightCloudWriting`-Grenze ermöglicht lokale Fakes. Restore erhält existierende
Tokens; Snapshotmarker ergänzen nur fehlende Aufträge. Ein alter ACK entfernt
weder einen neueren Eventtoken noch dessen Marker. Event-ACKs werden erst nach
bestätigtem Journalwrite aus der In-Memory-Queue entfernt. Ein fehlgeschlagener
Markerabbau bleibt gefahrlos wiederholbar. Ein noch ausstehender neuer Abschluss
wird durch einen alten Batch-ACK nicht als erfolgreich gemeldet.

Die interne Eventqueue und ihre ACK-Zuordnung verwenden Gruppe **und** Event-UUID
als Schlüssel. Identische UUIDs in unterschiedlichen Gruppenzonen können daher
keinen fremden Auftrag ersetzen. Recordnamen, Journalformat und Tokens ändern sich
dadurch nicht; auch die benannte Gruppe `default` bleibt eine eigene Identität.

Bei einem ausdrücklich erkannten Abschlusskonflikt bleibt der Auftrag erhalten;
es gibt keinen automatischen dauernden Konfliktloop. Expliziter Retry prüft erneut.
Ein abgesagter Debounceauftrag startet keine verspätete Arbeit.

Eventmerges behandeln die Abschlussphase unabhängig von `updatedAt`: Ein lokaler
angenommener Fakt überlebt ältere oder feldlose Cloudantworten und Tombstones.
Ein erstmals gelesener Cloudabschluss wird auch übernommen, wenn eine lokale
gewöhnliche Notiz neuer ist. Bei zwei unterschiedlichen Fakten bleibt das komplette
lokale Event bestehen; Felder der konkurrierenden Version werden nicht beigemischt.
Der Fehler bleibt lesbar und der zentrale Refresh meldet keinen Erfolg. Andere
Events und unveränderte Response-/Activity-/Presetregeln bleiben erhalten.

## Verbindlicher CloudKit-Feld- und Versionsvertrag

| Eigenschaft | Vertrag |
|---|---|
| Recordtyp | Bestehender `MovieNightEvent` |
| Neues Feld | `completionPayload` |
| CloudKit-Feldtyp | Optional **String**, JSON wie oben, kein Asset/Bytes-Feld |
| Record-ID / Routing / Parent | Unverändert; Event-UUID und bestehende Gruppenroute/-Root |
| Fehlendes lokales Feld | Bestehenden Serverwert erhalten; keine nil-Zuweisung |
| Explizites Löschen | In diesem PR nicht zugelassen; `null` ersetzt oder löscht nichts |
| Abschlussübernahme | Frischen Record lesen, gespeicherten Fakt prüfen, mit dessen Change-Tag und `.ifServerRecordUnchanged` speichern |

Auch gewöhnliche Eventupdates lesen den vorhandenen Record und erhalten dessen
Abschlussfeld. Bei gleichzeitiger Änderung schlägt die Versionsprüfung fehl;
der nächste Versuch muss neu lesen und den identischen Fakt bestätigen oder den
anderen als Konflikt melden. Auch die gleichzeitige Erstanlage ist bedingt.
Der einzelne tatsächliche Save-Result wird geprüft, nicht nur ein Operationende.

Nur Event-Saves erhalten diesen bedingten Pfad. Response-, Activity- und
Presetrecords behalten ihre bisherigen Changed-Keys-Batches. Erfolgreiche
Teilschritte sind idempotent wiederholbar, falls ein späterer Batchteil fehlschlägt.
Es gibt **keine** behauptete atomare Transaktion über Movie-, Rating- und
Filmabendrecords. CloudKit bietet für alte Event-Deleteoperationen keine atomare
Change-Tag-Bedingung; der lokale angenommene Fakt wird deshalb auch bei einem
entgegenkommenden Tombstone erhalten und als Konflikt erklärt.

### Manuelle Schema-Schritte

1. Im CloudKit Dashboard den bereits verwendeten Appcontainer und **Development**
   wählen. Im vorhandenen Recordtyp `MovieNightEvent` genau `completionPayload`
   als optionalen String ergänzen. Keine alten Felder/Raw-Values/Indizes löschen,
   keine Pflichtbelegung und keinen neuen Recordtyp anlegen. Ein neuer Index ist
   nicht erforderlich, da über das vorhandene Event gelesen wird.
2. Development-Schema speichern; mit dem Development-Build in privater/geteilter
   Gruppenroute und gegebenenfalls dem vorhandenen Legacyweg prüfen: alter
   Termin ohne Feld, Abschluss mit/ohne Film, Offline-Retry, zwei Geräte mit
   unterschiedlichem Abschluss sowie gewöhnliches Statusupdate danach.
3. Im Dashboard die Schemaänderung prüfen und gezielt nach **Production** deployen.
   Dort den bestehenden Recordtyp mit optionalem String-Feld kontrollieren.
   Bestehende Productiondaten werden nicht zurückgesetzt oder neu importiert.
4. Den entsprechenden Production-/TestFlight-Build mit vorhandenen Gruppen und
   Daten prüfen. Alte Clients lesen weiterhin ihre drei Statuswerte; die neue
   Abschlussphase ist nur in Clients mit diesem Modell verfügbar.

Diese Schritte werden nicht automatisch ausgeführt. Lokale Tests mit Fakes
benötigen weder Schemaänderung noch Cloudkonto. Vor der späteren öffentlichen
Abschlussoberfläche muss das Feld in der verwendeten Umgebung bereitstehen.

## Projektion, Datenbestand und nächste PRs

Home schließt vorhandene Abschlussfelder aus Fokus, offenen kommenden Antworten,
Zeitgrenzen und Aktionszulassung aus. Unlesbare Werte werden vorsichtshalber
ebenfalls gesperrt und niemals als bestätigte Durchführung bezeichnet. Kalender
und bestehendes Detail zeigen Abgeschlossen bzw. den lesbaren Quarantänefehler;
ein späterer `cancelled`-Status blendet den bestätigten Fakt im Kalender nicht aus.
Die automatische Zusagenlogik verändert solche Events nicht erneut.

Das vorhandene Vorschlagsmenü ist für solche Events deaktiviert. Seine Setter
prüfen auch einen inzwischen aktualisierten Termin erneut, sodass ein alter
Menürückruf keinen Abschluss als Vorschlag wieder öffnet oder nach abgelehnter
Löschung das Detail als vermeintlichen Erfolg schließt.

Es gibt keine öffentliche Abschluss-Schaltfläche, keine neue View-Pollingschleife
und keinen Wechsel von Tab-/Split-/Sheetbesitz. PR 4 muss dieselbe stabile
Auftragsidentität sowie getrennte Commit-/Retryergebnisse verwenden; PR 5 darf
die Oberfläche erst mit diesen vollständigen Übergängen anschließen. Bereits
bestätigte Abschlüsse sind keine Berechtigung zum stillen Überschreiben von Filmen.

Movie-/Backlog-Dateien, Sammlungszuordnung, Sichtungsdaten, Bewertungen,
Rating-/Movie-Outboxes, Entwürfe und Checkpoints werden durch diesen PR weder
migriert noch gelöscht oder neu gespeichert. Ihre Speicher- und Syncmodule
bleiben unverändert. Der Installer ersetzt ausschließlich geprüfte Quell-/Test-/
Vertragsdateien und greift nicht auf Appdaten zu.

## Validierungsgrenze

Neue Tests prüfen Modell/Altdaten/Quarantäne, echte lokale Dateigrenzen und
IO-Fakes, geordnete Writes, Neustart, Journalrestore/-fehler, Retry, späte ACKs,
Versionskonflikte einschließlich Erstanlage, parallele Refreshantworten,
ursprüngliche Gruppen-/Profil-/Eventrechte, Home/Kalender und vollständige
Datei-/Modellparität bestehender Filme, Textbewertungen, Outboxes und Entwürfe.
Alle Dateitests besitzen eigene `DataSafetyResources`; Transporte/Reader sind
lokal kontrolliert und erstellen keine Livecontainer oder TMDb-Anfragen.
Bestehende Regressionen und ihre Erwartungen bleiben unverändert.

Nach der lokalen PR-3-Xcode-Abnahme ergänzen die Revisionstests vollständige
Eventvergleiche über ältere/zeitgleiche Snapshots, neuere gewöhnliche Änderungen,
Neustart, Wiederholung, Journalrestore/ACK und Diskrecovery sowie unveränderte
Snapshot-/Journalbytes bei älteren konkurrierenden Abschlüssen. Die ursprüngliche
Persistenzregression bleibt bytegleich. Die Gruppenjournalfixture erzeugt jetzt
ein tatsächliches `group-b`-Event; alle bisherigen Assertions bleiben bestehen
und werden um vollständige Vergleiche nach Neustart ergänzt. Falsch geroutete
Events bleiben ausdrücklich abgewiesen. Timeouts und Testaktivierung ändern sich
nicht. Der Fix erfordert keine zusätzlichen Development-/Production-Schemaschritte;
die oben dokumentierten PR-3-Schritte gelten unverändert weiter.

Tatsächlich ausgeführte statische und Installerprüfungen stehen im Patchpaket.
Hier fehlen Swift, Xcode und Simulator. Debug/Release, betroffene Tests und
abschließend die gesamte bestehende Swift-/UI-Suite sowie native Darstellung,
VoiceOver und Performance bleiben lokal offen. Ein grüner nativer Lauf oder ein
Messgewinn wird nicht behauptet.
