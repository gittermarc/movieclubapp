# Start-, Abschluss- und Wiederholungsvertrag

## Stimmenstand der Terminentscheidung

„Stimmenstand neu laden“ verwendet im [Terminvergleich](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) die vorhandene `AppRefreshAction` mit `.pullToRefresh` im ursprünglichen Kontext. Während des Abrufs ist die Entscheidung gesperrt. Nur ein erfolgreicher passender Abruf bei weiterhin gültiger Aktivierung und Autorisierung liefert eine neue prüfbare Grundlage. Ein bereits gebundener Auftrag behält seine Auswertung. Es gibt keine zusätzliche Abfrageschleife und keinen automatischen Sendeversuch beim Aktualisieren.

## TMC-KALENDER – PR 3/5: persönliche Erinnerungen als Nachlauf

Die bestehende erfolgreiche `didComplete`-Closure behält Pushfreigabe und
Completion-/Poll-Recovery in derselben Reihenfolge. Danach wird lediglich der
prozessweite persönliche Reminderabgleich eingereiht. Weder dessen Settings-/
Pendingreads noch gehaltene Add-/Removeoperationen gehören zum Pflichtrefresh
oder werden von dessen Erfolg abgewartet. Der Besitzer verwendet dieselben
Stores und ausschließlich tatsächliche Domainread-/lokale Mutationsbelege;
keine weitere Discovery-/Refreshkaskade oder Viewpollingschleife entsteht.
Accountwechsel pausiert Reminder vor der bestehenden Readinvalidierung und
erhält persönliche Wünsche. Details: MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md.

## TMC-PLANUNG-PR 04/12

Polls/Ballots verwenden denselben MovieNight-Domainread und dieselbe Dirty-Queue.
Ein versionierter vollständiger Backfill vor dem Delta gleicht bereits durch
Altclients fortgeschrittene movieNights-Tokens aus. Erst der bestätigte gemeinsame
Snapshotwrite unter ursprünglicher Aktivierung und Account-/Routinggeneration
markiert die Migration und quittiert den deferred Zonentoken. Poll-Capability- und
Teilreadfehler sind kein leerer Erfolg; Eventread und Pollread haben getrennte
tatsächliche Zustände. Keine neue Refreshkaskade, Viewpolling oder automatische
Gruppen-/Profilwahl. Details: MOVIE_NIGHT_POLL_CONTRACT.md.

## TMC-PLANUNG-PR 01/12

Planungsannahmen verwenden den vorhandenen MovieNight-Persistenceactor und dessen
Taskkette. Snapshot-Recovery ergänzt ausschließlich die bestehende Dirty-Queue
beim bisherigen Storeload bzw. aktuellen Domainrefresh. Die Liveumgebung injiziert
deren neue Schreibzulassung aus denselben Movie-/User-/Night-/Gruppenbesitzern;
keine neue Sammlung, Refreshkaskade, Pollingschleife oder automatische Auswahl.
Originale volle Aktivierung und Discovery-/Account-/Routinggenerationen gelten
vor/nach Awaits weiter, auch vor Cloudfetch/Save/ACK. Nach Neustart sind persistierte
Aktivierungen nur Audit und brauchen aktuelle Rechte desselben ausgewählten
ursprünglichen Mitglieds. Details: MOVIE_NIGHT_PLANNING_CONTRACT.md.

## Ergänzung TMC-RUNTIME-FIX 1/1

Die Runtimegrenze ist nun im separaten `RUNTIME_ISOLATION_CONTRACT.md` dokumentiert: früh erfasste typisierte Startentscheidung, keine Isolation durch passive Frameworkverfügbarkeit, dauerhafte Sperre bei später nachgewiesenem aktivem Testbetrieb und feste lesbare Gründe. Die nachfolgende Refreshzuständigkeit, Abschluss-/Wiederholungspolitik und Generationen bleiben unverändert. Eine Runtime-Sperre ist weiterhin kein erfolgreicher Gruppenabruf und kein Beleg eines fehlenden Gruppenbestands. Die spätere historische Aussage „DataSafetyRuntime bleibt unverändert“ bezieht sich auf den damaligen Nacharbeit-PR 3.

## Besitz und sofort verfügbare Daten

`FilmfreaksLiveAppEnvironment` besitzt weiterhin je einen Movie-, User-, MovieNight-, Goals- und Gruppenstore sowie einen `AppRefreshCoordinator` für alle Fenster. Ihre Initialisierung lädt gespeicherte Auswahl und lokale Daten. Die Cloudprüfung verlängert weder Splash noch Quickstart und aktiviert keine andere Gruppe. Ein Fehler löscht keine Auswahl, Profile, Kontexte, Filme, Entwürfe oder Outboxeinträge.

Die Livekonfiguration setzt ausschließlich `automaticallyLoadInitialCloudData: false` für MovieStore und UserStore. `useCloud` und `automaticallyStartCloudSync` bleiben aktiv. Writer, Dirty-Journal-Wiederherstellung, lokale Annahme und Flushbeobachter behalten ihre bisherigen Verträge. Die neue Option hat aus Kompatibilitätsgründen standardmäßig den Wert `true`.

Tatsächliche MovieStore-Aktivierung meldet den vollständigen `MovieRatingWriteContext` synchron. Mitglieder, Filmabende und Ziele übernehmen ihn idempotent; eine normale Aktualisierung derselben Aktivierung lädt weder Profile neu noch setzt sie die Auswahl zurück. Metadaten-/Profiländerung und Gruppenaktivierung sind getrennte Vorgänge.

## Aufruf und tatsächlicher Abschluss

`await appRefresh.request(reason:context:)` liefert `AppRefreshResult`. Die gemeinsame Environmentaktion ist derselbe Aufruf, kein neuer Koordinator. Liveansichten, Start/Aktivierung, Pull-to-refresh, Settings-/Gruppenretry, Share-Acceptance und appweite Recovery verwenden ihn. Vorhandene eigenständige Store-APIs bleiben benutzbar; mit installiertem appweitem Besitzer delegieren ihre Void-Einstiege abwartbar, ihre Result-Einstiege führen den eigentlichen Domainread aus und delegieren nicht rekursiv.

| Ergebnis | Bedeutung |
|---|---|
| `.succeeded` | Relevantes Routing bestätigt und sämtliche erforderlichen Domainreads erfolgreich abgeschlossen beziehungsweise durch einen passenden aktuellen Erfolg erfüllt. |
| `.localOnly` | Lokale Auswahl nach ausreichend vollständiger erfolgreicher Discovery; kein behaupteter Cloud-Domainread. |
| `.blocked` | Bestätigtes Fehlen, fehlende Berechtigung oder nicht nutzbarer Account; keine fremde Gruppe aktiviert. |
| `.failed` | Ungeklärter/temporärer Abruf oder ein fehlgeschlagener/übersprungener Pflichtread; lokale Daten bleiben nutzbar. |
| `.superseded` | Anfrage, Verbraucher, Accountlauf oder vollständige Aktivierung entwertet. Kein alter Erfolg/Fehler wird veröffentlicht. |

`discovery` bleibt der typisierte PR-2-Snapshot mit beiden Scopes. `domains` enthält tatsächliche `DomainRefreshResult`s für Filme, Mitglieder, Filmabende und Ziele. `.skipped` ist für eine erforderliche Cloud-Domain unvollständig. Eine gültige kürzlich erfolgreich abgeschlossene identische Anfrage darf ausdrücklich `.succeeded` zurückgeben, ohne erneut zu lesen. Writerstatus, Arraylänge und die Rückkehr einer intern fehlerfangenden Void-Methode reichen nicht als Read-Nachweis.

Nach Discovery muss die Zielgruppe aktuell bestätigt sein. Ein Teilerfolg darf die bestätigte relevante Gruppe nutzbar lassen; ungeklärte andere Scopes behalten ihren Fehler und können begrenzt nachgeprüft werden. Eine UUID ohne gültigen `GroupContext` erhält nie den Publicweg. Ausschließlich der bestehende echte Nicht-UUID-Legacyweg darf nach ausreichend vollständiger Discovery weiterverwendet werden.

Danach folgen Writer-Flush, Filme, Mitglieder, Filmabende und Ziele. Der Settingsauftrag enthält zusätzlich `retryPendingRatings`. Dieser Wunsch bleibt innerhalb derselben Aktivierung bis zum tatsächlich zugelassenen Flush erhalten, auch wenn zunächst Account/Routing fehlen und später ein Netzwerk-/Accountereignis die Wiederholung auslöst. Ein neuer Gruppenwechsel verwirft den alten Aktivierungswunsch.

## Teilen, Folgearbeit und Abbruch

Der Koordinator führt Kaskaden seriell aus. Gleiche Aktivierung, gleicher Accountlauf und ausreichende Frische/Retryanforderung teilen passende laufende Arbeit. Ein stärkerer Wunsch erhält maximal einen zusammengeführten Folgeauftrag. Bereits darauf angewiesene Aufrufer warten dessen tatsächlichen Abschluss ab; zusätzliche gleiche Wünsche erzeugen keine parallele Kaskade.

Wird Routing während eines laufenden Abrufs entwertet oder erst verfügbar, fordert `.routingChanged` ausdrücklich den einen frischen Nachlauf an, auch wenn der vorherige Auftrag bereits `force` verlangte. Die Liveverdrahtung unterscheidet diese entwertete Inventur von den erfolgreich übernommenen eigenen Discovery-Upserts, damit gewöhnliche Metadatenbenachrichtigungen keine fortlaufenden Zusatzkaskaden erzeugen.

Die Stores verwenden die bestehende `CloudRefreshCompletion` beziehungsweise gespeicherte laufende Goalsarbeit und passende Receipts. Ein fehlgeschlagener früher gewöhnlicher Abruf erfüllt einen späteren erforderlichen Appabruf nicht: Nach seinem Ende wird höchstens ein gemeinsamer geeigneter Folgeabruf gestartet und abgewartet. Ein bereits app-eigener fehlgeschlagener Abruf liefert seinen tatsächlichen Fehler an alle passenden Wartenden; das Wiederholungsbudget liegt beim gemeinsamen Besitzer.

Die bisherige eigenständige Semantik von `waitForCurrentRefresh: true` bleibt „laufendes Ende abwarten, anschließend den eigenen Abruf anfordern“ und wird nicht als reiner Join ausgelegt. Die App verwendet für passende Joins die neuen Result-APIs. Ein Verbraucher kann sein Warten abbrechen, ohne die von anderen benötigte Arbeit zu beenden. Nicht abbrechbare Dienstantworten werden vor dem nächsten gleichartigen Abruf auslaufen gelassen und dürfen nach Entwertung nichts mehr übernehmen.

## Generationen und Wiederholung

Jeder Appauftrag erfasst Laufzeit-, Kontextgeneration und vollständigen `MovieRatingWriteContext` einschließlich `activationID`. Nach jedem asynchronen Schritt werden sie erneut geprüft, zusätzlich zum Discoveryticket und den Domain-/Routingrevisionen. A→B→A reaktiviert keinen alten Auftrag. Alte Fehler sind genauso ungültig wie alte Erfolge.

Die Gruppeninventur ist accountweit. Eine ausgewählte Gruppenaktivierung entwertet Domainreads, aber nicht automatisch den Accountlauf der Inventur. Accountwechsel entwerten Discovery und Domainreads synchron; Metadatenänderungen entwerten nur ihre Anfrage-/Revisionsebene. Keine Entwertung löscht gespeicherte Daten oder beweist einen Gruppenaustritt.

Ein appweiter Netzwerkbeobachter reagiert auf Offline→Online, ein Accountbeobachter auf `CKAccountChanged`. Vorübergehende Fehler können im selben Lauf wiederhergestellt werden. Automatisch folgen maximal zwei zusammengeführte Versuche. Vorhandene `retryAfter`-Hinweise bestimmen mindestens die Wartezeit; ansonsten ist sie 1 beziehungsweise 2 Sekunden. Neue externe Auslöser beginnen ein neues begrenztes Budget. Offlinezustand, Cancel und Kontext-/Accountwechsel entwerten geplante Timer; veraltete Ereignistasks prüfen ihren erfassten Token vor dem Start. `.noAccount`, `.restricted`, bestätigtes Fehlen und fehlende Berechtigung starten keine dauernde automatische Wiederholung. Views besitzen keine Pollingschleife.

## Push und Bewertungscheckpoint

Die exklusive Inbox und ihre Bereitschafts-/Quickstartpufferung bleiben erhalten. `AppPushNavigationServices.live` prüft den Root vor Aktivierung. Im geschützten Aktivierungsschritt übernimmt sie ausschließlich die eigene Routingrevision. Während des nachfolgenden gemeinsamen Refreshs darf dessen neue Discoveryanfrage die Lesezuständigkeit übernehmen; Accountlauf, adoptierte Revision und vollständige Aktivierung müssen weiterhin stimmen. Nach erfolgreicher Kaskade folgt erneut ein tatsächlicher exakter Rootread. Die abschließende Navigation verwendet wieder dessen striktes aktuelles Ticket und löst Film-/Rating-/Terminziele aus dem aktuellen Store auf.

Alle vorhandenen fensterübergreifenden Checkpoint-/Close-Verträge gelten vor Aktivierung und Zielnavigation weiter. Auch Löschen/Verlassen prüft nach dem Cloudawait vor lokalem Cleanup erneut Editoren, die inzwischen geöffnet wurden. Schreibfehler lassen den Editor und neue Eingaben bestehen; es gibt keine automatische Bewertungsabgabe.

Nur wegen vorübergehender Auflösung/Refresh pausierte Pushaufträge werden nach erfolgreicher gemeinsamer Arbeit automatisch wieder freigegeben. Ein fehlgeschlagener Bewertungscheckpoint bleibt ausdrücklich pausiert. Die vorhandene sichtbare Aktion „Mitteilung öffnen“ erlaubt eine ausdrückliche Wiederaufnahme; ein reiner Resolverfehler erzeugt keine unbeschränkte Erfolg→Push→Retry-Schleife.

## Prüfung und Gerätebefund

Automatisierte Tests injizieren lokale Discovery-/Domainleser, isolierte Persistenz und manuell freigebbare Gates. `DataSafetyRuntime` bleibt unverändert. Build, vollständige Swift-/UI-Testläufe und derselbe installierte Build über Xcode sowie danach vom Homescreen sind lokal zu prüfen. Dieser PR behauptet weder eine konkrete Signing-/Containerursache noch einen hier nicht reproduzierten Gerätefehler als behoben.

## Ergänzung TMC-QUALITAET – PR 6/7: optionale Filmnacharbeit

Der erfolgreiche Moviepflichtread endet nach tatsächlichem erfolgreichem Movie-
und Ratingsread, dauerhafter Übernahme des zusammengehörigen Baselinestands und
vorhandenem Baselinecommit unter den ursprünglichen gültigen Rechten. Ein
fehlgeschlagener/übersprungener Pflichtread bleibt erfolglos. Readreceipts,
passende Joins und die Behandlung früher fehlgeschlagener Reads werden durch
optionale Metadaten nicht abgeschwächt.

Nach einem solchen Erfolg wird Castarbeit lediglich beim besessenen endlichen
Nachlauf eingeplant. Sie wird nicht abgewartet und besitzt weder
CloudRefreshCompletion noch AppRefreshResult oder isRefreshingFromCloud.
Gehaltene, fehlgeschlagene oder leere Credits-/Goalsdetailsantworten dürfen
Pflichtrefresh, dessen Wartende, Splash und die bestehende Completion-/
Poll-Recovery nicht aufhalten. FilmfreaksLiveAppEnvironment+Refresh behält seine
zentrale Reihenfolge und die vorhandenen Erfolgsvoraussetzungen der Recovery.

Init und erfolgreiche spätere Reads verwenden denselben Castnachlaufbesitzer.
Die vorhandene Goalsnacharbeit nutzt denselben optionalen Transportdienst.
Endliche Snapshots, höchstens ein zusammengeführter wartender Snapshot,
Endpoint-/TMDb-Sharing und insgesamt höchstens drei tatsächliche optionale
Credits-/Detailsaufrufe begrenzen diese Arbeit. Es gibt keine zweite
Filmsammlung, neue Transport-/Cloudqueue, Pflichtdomain, eigene Metadatenwrite-
Trigger oder Refreshkaskade. Die 20er-Grenze bewusster Planungsaktionen bleibt
bei ihrem eigenen Dienst und gilt nicht für die vollständige Castmigration.

Nachläufe behalten vollständigen ursprünglichen MovieRatingWriteContext samt
activationID, Runtime-ID, Routingrevision, Reparaturgeneration sowie passende
Quellen-/Listen-/Castrevisionen. Wechsel und Rundläufe entwerten alte Rechte;
ein später alter Abschluss darf keinen Nachfolgelauf löschen. Patches ändern
ausschließlich erlaubte Metadaten auf den aktuellen vollständigen Modellen und
benutzen die unveränderten didSet-/Dirty-Journal-/Persistenzgrenzen.

Quellgebundene Belege sperren erneute Netzversuche nach Fehlern
mindestens 15 Minuten und verwenden erfolgreiche Antworten einschließlich
leerer Credits 24 Stunden wieder. Nur ein späterer äußerer Trigger prüft diese
Grenzen; keine Timer oder Retrykette. Neue Quellenidentität entwertet alte
Belege. Fehler, erfolgreich leere Credits und Details ohne sämtliche Goalsfelder
samt Zeitgrenzen sowie stabile
Quellenidentitäten werden lokal über Neustarts erhalten; vollständige positive
Payloads bleiben ausschließlich im RAM. Diese Belege sind keine Cloudqueue.
Leere Credits löschen keine Legacyinformationen. Popularityseeds
kommen ohne weitere Personrequests; ihr tatsächlicher Beobachtungszeitpunkt
bleibt erhalten. Die bestehende Personenfrische wird erst in PR 7 geändert.
Details und Testanforderungen: QUALITY_CONTRACT.md, Erweiterung PR 6/7.
