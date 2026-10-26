# Gemeinsame Terminabstimmungen – TMC-PLANUNG-PR 04–05/12

## PR-05-Nachtrag vom 26.10.2026 – Fehlendes Cloudschema

Der Gerätebefund Did not find record type: MovieNightPollBallot belegt einen
fehlenden Antworttyp in der Umgebung des laufenden Builds. Auch wenn ein Poll
schon gespeichert werden kann, sind beide Typen samt Queryindizes erforderlich.
Das Schema wird weiterhin ausschließlich manuell nach der Tabelle unten
eingerichtet. Keine automatische Probeabstimmung/-stimme, Public-Ersatzroute,
Tokenlöschung oder fiktiver Leerstand behebt diesen Zustand.

Die Liste bündelt denselben Cloudfehler zu einem erklärten Hinweis und zeigt
keine rohen CKError-Dumps. Eigenständige lokale/quarantänisierte Datenfehler
bleiben getrennt. Ein einzelner bestätigter Upload ist keine Bestätigung des
gesamten Abrufs. Home beobachtet den Pollread separat und benennt das fehlende
Schema. Nach dessen Einrichtung muss derselbe zentrale Refresh erfolgreich
abschließen; erst dann werden Fehler, Backfillmarker und Token regulär geklärt.
Weitere gleichzeitig vorhandene Fehler bleiben sichtbar. Formatversionen und
CloudKit-Schemaanforderungen entsprechen unverändert PR 04.

## PR 05 – Produktive Oberfläche und konkrete Zustände

PR 05 ergänzt ausschließlich die Bedienung der folgenden PR-04-Domain. Im
Planungshub stehen Kalender, Roulette und Abstimmungen. Die vorhandene Clubroute
kann Abstimmungen ausdrücklich öffnen. Kein sechster Tab, weiterer Stack,
Live-Store, Viewpoller, Ergebnisabend oder künstlicher Homefokus wird eingeführt.
Der Listenhost liest vorhandene Storewerte; nur Erneut laden fordert denselben
zentralen Refresh an. Keine Repositoryaufrufe aus Zellen oder onAppear.

| Oberfläche/Zustand | Verhalten |
|---|---|
| Keine Gruppe | Auswahlhinweis; keine leere bestätigte Cloudliste und keine automatische Auswahl |
| Keine aktuelle Person | Umfragen lesen; Profilauswahl für eigene Antworten/Erstellung |
| Laden / lokale Datei nicht lesbar | Eigener Lade-/Fehlerzustand, keine erfundene leere Sammlung |
| Gruppe fehlt / Rechte entzogen | Bestätigten Discoverybefund benennen, erhaltene lokale Daten lesbar |
| Vorübergehender Cloudfehler / ungeprüfter Read | Gespeicherten Stand und Abrufproblem erklären; kein gelesener leerer Erfolg |
| Leere gültig gelesene Sammlung | Offene und vergangene Bereiche mit passenden Leerhinweisen |
| Offen / vergangene Optionen | Aktuelle eigene Antworten bearbeitbar, einzelne Optionen dürfen offen bleiben; vergangene Zeitpunkte bleiben sichtbar markiert |
| Abgebrochen / später aufgelöst / unbekannt | Lesbare Metadaten und unterstützte Inhalte erhalten; keine aktive Abstimm-/Erstelleraktion |
| Eigene Antwort verändert | Explizite Aktion Antworten speichern; unverändert keine Operation |
| Lokal angenommen / Sync ausstehend | Dauerhafte Annahme ausdrücklich benennen; Cloudfehler löscht die Antwort nicht |
| Cloudfehler nach Annahme | Lokalen Erfolg und fehlgeschlagene Synchronisierung gleichzeitig anzeigen |
| Bestätigter ACK | Beobachtbarer Annahmebeleg aktualisiert die Pendingdarstellung ohne weiteren Read |
| Speicher-/Read-backfehler | Eingabe und exakten Command behalten; Speicherung prüfen verwendet dieselbe Operations-ID |
| Fremder eigener Ballot / Informationskonflikt | Lokale Eingabe unverändert halten; aktuellen gespeicherten Stand zeigen, Baseline nur ausdrücklich prüfen; keine Union und kein automatisches Rebase |
| Kontextwechsel / bestätigter Rechteverlust | Ursprüngliche Sitzung für neue Mutationen sperren; zurückkehrendes A erneuert sie nicht |

Erstellung beginnt mit zwei leeren Datum-/Uhrzeilen, ohne veröffentlichbare
Date.now-Defaults. Zwei bis zwölf Optionen sind vor Veröffentlichung hinzufügbar
und entfernbar. Titel 1–80 und Notiz bis 1000 Zeichen werden nicht gekürzt.
TT.MM.JJJJ und HH:mm werden strikt in der angegebenen Planungszeitzone aufgelöst.
Kalendernormalisierung darf keine ungültigen Tage/Frühlingslücken verschieben;
bei wiederholter Winterzeit muss ausdrücklich erstes/zweites Vorkommen gewählt
werden. Duplikate sind gleiche UTC-Zeitpunkte. Vorschau nennt Wochentag, Datum,
Uhrzeit und Zone; abweichende Geräteanzeigezone wird erklärt. Publication nutzt
unverändert die PR-04-Validierung und deren erneute aktuelle Uhr an der Diskgrenze.

Eigene Ballots behalten originale Poll-/Ballotbaseline und Aktivierung. Jede
Option bietet Passt, Vielleicht, Passt nicht und Offen mit mindestens 44 Punkten.
Die gesamte eigene Menge wird ausdrücklich gespeichert, keine fremde Person
beschrieben. Ein neuer Command erhält eigene Authority, ersetzt aber niemals
die originale Sitzungszulassung. Ein exakter Read-back-Retry bleibt derselbe
Auftrag. Nach Annahme stammt die neue eigene Baseline aus genau dessen Receipt;
ein schon neuerer Snapshot verlangt wiederum Prüfung. Erneutes Öffnen verändert
keine Abstimmung und speichert keine unveränderte Antwort automatisch.

Vergleich verwendet aktuelle UserStore-Mitglieder und Namen sowie die bestehende
reine Auswertung. Entfernte Personen bleiben Historie, erzeugen keine weiteren
Teilnehmer; neue Mitglieder sind offen. Die Übersicht nennt alle vier Zählungen,
wer wie geantwortet hat und sichtbare Gleichstände statt eines eindeutigen Siegers.
Eine breite reguläre Ansicht kann eine beschriftete Matrix verwenden; iPhone,
schmale Spalten und Accessibilitygrößen zeigen dieselben Informationen vertikal.
Eine Terminpräferenz ist ausdrücklich noch keine Zusage zum Filmabend.

Erstellerinformationen bleiben von unveränderlichen Optionen getrennt. Titel/
Notiz sind bearbeitbar, Abbruch benötigt eine ausdrückliche Bestätigung. Andere
Personen erhalten nur die eigene Antwortbearbeitung, solange die Umfrage offen
ist. Unbekannte äußere/innere Daten bleiben schreibgesperrt und unverändert.

Die Inlineeditoren hängen am vorhandenen Rating-/Fensterhandoff, speichern dabei
jedoch keinen Ratingentwurf. Globale Ziel-/Tab-/Bereichs-/Kontextwechsel warten
auf ausdrückliches Verwerfen und tatsächliches Entfernen. Weiter bearbeiten
verwirft den wartenden Navigationsauftrag. Lokales Schließen und interaktives
Schließen sind ebenfalls geschützt, während Speicherung wird nicht geschlossen.
Handoffregistrierungen ersetzen keinen aktiven Ratinghost; beim Wechsel zwischen
Pollteilflächen wird dessen tatsächliche Freigabe abgewartet. Aufgeschobene
Registrierungen bereits entfernter Teilflächen verfallen. Neue Zielaufrufe
prüfen nach dem Ratingcheckpoint erneut ihren vollständigen Originalkontext.

Snapshot bleibt Version 4, Poll-/Ballotschema bleibt 1. Published-Receiptmetadaten
sind nur eine Beobachtbarkeitsänderung. PR 05 ergänzt keine CloudKit-Felder,
Recordtypen, Queryindizes oder ACLs. Die PR-04-Schritte unten bleiben Voraussetzung;
es wurde weder Development-/Production-Schema noch Berechtigung geändert.
Ergebnisübernahme bleibt ein separater Auftrag in PR 06, ohne Platzhalteraktion.

Neue isolierte Model-/Projektions-/Datei-/Handofftests und offener nativer
Abnahmeweg stehen in SERIES_ACCEPTANCE.md; tatsächlich ausgeführte Checks im
Lieferpaket in VALIDATION.md. Historische PR-04-Umfangsaussagen darunter beschreiben
deren ursprünglichen Abschluss vor Einführung dieser Oberfläche.

## Umfang und Besitzer

PR 04 implementiert Modelle, reine Regeln, bestätigte Storeaktionen, lokale
Persistenz, Dirty-Journal, bedingten Cloudtransport und den zentralen Domainread.
Es gibt noch keine Abstimmungsoberfläche und keine Übernahme eines Ergebnisses.
Eine Umfrage ist kein MovieNightEvent. Ihre einmal reservierte resultEventID
erzeugt weder Home- noch Kalendertermin oder Aktivität. PR 5 baut die Bedienung;
PR 6 übernimmt ausschließlich eine ausdrücklich bestätigte Auswahl.

Der bestehende MovieNightStore besitzt pollsByGroup und pollBallotsByGroup.
Spezialisierte Dateien unter MovieNights/Polls enthalten Regeln und Adapter.
Der bisherige Persistenceactor, dessen Taskkette, derselbe Cloudkoordinator und
dieselbe Dirty-Journaldatei bleiben zuständig. Kein weiterer Live-PollStore,
Refreshbesitzer, Timer oder Viewpoller wird eingeführt. Fünf Tabs und sämtliche
Rating-, Draft-, Sheet-, Checkpoint-, Push- und Mehrfensterverträge gelten weiter.
Planen und Abstimmen ändern keine Filme, Sichtungen, Ratings oder Entwurfsdateien.
Der ausdrückliche Abschlussablauf bleibt allein für deren Übernahme zuständig.

## Produktregeln und reine Auswertung

Ein Poll hat Schema 1, stabile UUID, Originalgruppe, creatorID, Titel, optionale
Notiz, createdAt/updatedAt, Inhalts- und Statuspayload, Mutationsrevision und
reservierte Ergebnis-Event-UUID. Identitäten, Ersteller, Anlagezeit, Ergebnis-ID
und Optionspayload ändern sich nach Veröffentlichung nicht. Ergebnis-IDs dürfen
innerhalb derselben Gruppe weder von einem anderen Poll reserviert noch von
einem bestehenden Event verwendet werden. Andere Gruppen sind unabhängig.

MovieNightPollLimits benennt Titelgrenze 80, Notizgrenze 1000 sowie 2 bis 12
Optionen. Swift-Zeichen werden gezählt; Grenzen kürzen keinen Text. Leere bzw.
nur aus Leerraum bestehende Titel sind ungültig. Date-Inhalt Schema 1 benennt
den Typ date, contentRevision und planningTimeZoneID. Jede Option besitzt eigene
UUID und utcMinute, eine ganze Unixminute in UTC; start ist genau dieser
Zeitpunkt. Veröffentlichung verlangt verschiedene IDs und Zeitpunkte in der
Zukunft sowie eine gültige IANA-Zeitzone. Produktionsannahme prüft die aktuelle
Uhr erneut an der synchronen Diskgrenze. Tests können eine feste Uhr injizieren.
Nicht minutengenaue Date-Eingaben werden abgewiesen, nicht gerundet. Die Zeitzone
beschreibt die ursprüngliche Planung, nicht eine lokale 24-Stunden-Rechnung.
Auch zwei gleich angezeigte Uhrzeiten beim Winterzeitwechsel bleiben durch
ihre verschiedenen UTC-Zeitpunkte unterscheidbar. Abgelaufene Optionen bleiben.

Statuspayload Schema 1 kennt open und terminal cancelled. Der aktuelle Ersteller
darf Titel/Notiz ändern oder ausdrücklich abbrechen; andere Optionsmengen
verlangen einen neuen Poll. Informationsänderungen entwerten keine gültige
Stimme und keine noch zur unveränderlichen Optionsmenge passende Ballotbaseline.
Keine Wiederöffnung und kein nutzerseitiges Hard-Delete in diesem PR.

Ein Ballot ist der vollständige eigene Antwortsatz für genau Gruppe/Poll/Mitglied.
Sein gemeinsamer Umschlag besitzt Schema, Mutationsrevision und updatedAt;
Date-Ballotpayload Schema 1 trägt contentRevision und eine Liste eindeutiger
optionID/decision-Paare. Entscheidungen: yes (Passt), maybe (Vielleicht), no
(Passt nicht). Fehlende Optionen bleiben offen. Nur die aktuell ausgewählte
tatsächliche Person darf ihren eigenen gesamten Satz ersetzen. Rücknahme ist ein
neuer Ballot mit leerem Antwortsatz und eigener Revision, auch wenn lokal zuvor
kein Ballot bekannt war. Er wird nicht gelöscht. Dadurch kann ein älterer
nil-Baseline-Upload keine ausdrücklich zurückgenommene Antwort wiederherstellen.

Die reine MovieNightDatePollEvaluation zählt nur aktuelle Mitglieder, passende
Originalgruppen/Polls und gültige unveränderliche Inhaltsrevisionen. Ungültige
oder mehrdeutige Ballotkopien, fremde Optionen und unbekannte Daten werden nicht
zu gültigen Stimmen vereinigt. Ausgetretene Mitglieder bleiben Historie, neue
Mitglieder sind offen. Ergebnis je Option: Ja/Vielleicht/Nein/Offen, eigene
Entscheidung und Rang. Ordnung: Ja absteigend, Vielleicht absteigend, UTC-Termin
aufsteigend, UUID aufsteigend. Gleiche Ja-/Vielleichtzahlen behalten denselben
Wettbewerbsrang und isTied, auch wenn Termin/UUID die Anzeige deterministisch
ordnen. usedBallotRevisions dokumentiert genau die verwendeten Mitgliedsrevisionen.
Keine automatische Terminwahl, Teilnahmezusage oder Filmbewertung.

## Unbekannte Daten und Versionen

Poll-/Ballot-Umschläge bewahren zusätzliche unbekannte Felder. Inhalts- und
Statuspayloads bewahren ihren ursprünglichen String bzw. JSON-Wert; unbekannte
Typen, Schemas, Statuswerte, Zusatzschlüssel und beschädigte Payloads sind lesbar
aufbewahrte, gesperrte Zustände. Sie werden weder zu date/open noch zu leeren
Stimmen umgedeutet. Ein späterer Filmtyp ergänzt getrennte typspezifische Inhalte,
Validierung und Auswertung; der kleine gemeinsame Umschlag benötigt kein
universelles Formularframework. Filmabstimmungen sind nicht vorgezogen.

Lokaler Snapshot hat nun tatsächlich Schema 4 und einen Decoder-Guard 1 bis 4.
Die früheren Versionen 1 bis 3 bleiben lesbar, fehlende Pollfelder sind Legacy.
Vorhandenes null, unbekannte äußere Snapshotversion oder unlesbare Metadaten sind
keine erfolgreich gelesenen leeren Sammlungen. Lesen schreibt keine Migration.
Alle bestätigten Writes verwenden Version 4, auch Abschluss-/Planning-/ACKpfade.
Neue Felder: pollsByGroup, pollBallotsByGroup, pollRecords, pollBackfillVersions,
pollIssues, pollCloudOpaqueRecords, pollRemovedKeys und pollBallotRemovedKeys.

Fehlerhafte einzelne Poll-/Ballot-/Receiptzeilen bleiben als Roh-JSON an ihrer
ursprünglichen Sammlungsgrenze erhalten. Lesbare Nachbarn gehen nicht verloren.
Erkennbare betroffene Identitäten sperren nur das betreffende Ziel; bei fehlender
Identität gilt die notwendige konservative Sperre. Nicht decodierbare Cloudrecords
werden mit sicherem CKRecord-Archiv separat erhalten. Bestätigte Tombstones sind
monoton und gruppengebunden, auch für opaque Records mit fehlerhaften Namen.
completionPayload und bestehende Abschluss-Recoverymarker bleiben unabhängig
bytegleich geschützt. Ältere lokale Snapshotwrites können neue Receipts,
Rücknahmen, Abbrüche oder Löschbelege nicht entfernen. Downgrade auf einen Client
mit Snapshotguard 1 bis 3 ist keine unterstützte lokale Migration.

## Aktion, Commit, Wiederaufnahme und Konflikt

MovieNightPollCommand erfasst stabile Operations-ID und vollständige originale
Fachbaseline. MovieNightPollCanonical verwendet denselben Unixsekunden-Codec an
Store-, Disk- und Cloudgrenzen; feinste Date-Epochendifferenzen werden nicht durch
globale Vergleichstoleranzen verborgen. Ein identischer Retry liest denselben
Bestätigungsbeleg; neue Eingaben brauchen eine neue Operation/Baseline.

MovieNightStore.performPoll verwendet die vorhandene MovieNightPlanningAuthority:
vollständiger MovieRatingWriteContext mit activationID, ausgewähltes aktuelles
Mitglied, Usergruppenaktivierung, Night-Aktivierung und aktuelle Discovery-/Account-
und Routingzulassung. Nach relevanten Awaits wird erneut geprüft. Quellenleases
entwerten auch Entfernen/Wiedereinsetzen oder Änderung der ursprünglichen eigenen
Ballotbaseline; reine Pollinformationen entwerten Stimmen nicht. A → B → A
belebt keine Rechte. Rollen sind keine CloudKit-ACL. Keine automatische Auswahl
von Gruppe/Profil und keine Offlinezulassung über einen ungeklärten Account.

Read, Baselinevergleich, Patch, Receipt in derselben Datei, atomarer Write und
exakter Byte-Read-back laufen in einem Actor-Turn unter dem ursprünglichen
Permit. pollRecords Schema 1 enthält Command, Actor-/Aktivierungs-Auditdaten,
angenommenen Poll oder Ballot, cloudPending und optional sourceRemoved. Nur ein
passender gruppen- und operationsgebundener ACK ändert cloudPending. Historische
Receipts bleiben zur Idempotenz erhalten. Sie sind Recoverymarker und keine
zweite Transportoutbox. Bei Dirty-Journalfehler bleibt die bereits bestätigte
lokale Annahme gesichert und ergänzt dieselbe Queue bei Load/Domainrefresh.

| Ergebnis | Nachweis |
|---|---|
| unchanged | Geprüfte unveränderte Informationen/Antworten, kein neuer Write |
| acceptedPendingSync(id) | Exakter bestätigter lokaler Commit mit Recoverybeleg; Cloud noch ausstehend |
| confirmed(id) | Bestätigte lokale Annahme ohne Cloudwriter oder bereits quittierter identischer Auftrag |
| conflict(message) | Veraltete/entfernte/gesperrte Quelle, ungültiger Inhalt oder konkurrierende eigene Baseline |
| permissionDenied | Fehlendes fachliches oder tatsächlich bestätigtes Schreibrecht |
| invalidContext | Ursprüngliche Aktivierung/Zulassung ist entwertet |
| storageFailure(message) | Keine an dieser IO-Grenze bestätigte lokale Annahme; denselben Auftrag erneut prüfen |

Ein Read-back-Fehler kann bereits geschriebene Bytes hinterlassen. Ein Retry
verwendet deshalb dieselbe ID statt eine zweite Mutation zu erzeugen. Void-Flush,
Taskende und best-effort Save sind keine Commitnachweise. Nach Kontextverlust
bereits linearisiert angenommene Arbeit bleibt unter ihrer Originalgruppe
haltbar, ohne alte Veröffentlichungsrechte zu beleben.

## Dieselbe Outbox und Cloudkonkurrenz

Das bestehende Dirty-Journal ergänzt poll und pollBallot sowie pollRecords.
Ein Queueeintrag enthält die geordnete Kette genau eines Records. Zwei Mitglieder
haben verschiedene Recordnamen und überschreiben sich nicht. Dieselbe Person
auf zwei Geräten vergleicht dagegen exakt ihre ganze bisherige Ballotbaseline.
Keine Vereinigung, kein LWW nach Gerätezeit und kein automatisches Rebase.
Rücknahmen und Abbruch sind neue Revisionen. Alte Uploads werden durch fachliche
Baseline und ifServerRecordUnchanged begrenzt. Ein exakt schon angewandter Präfix
kann nach verlorenem ACK bestätigt werden. Ein alter ACK entfernt keinen neueren
Queuetoken und keinen Beleg in einer anderen Gruppe mit gleicher Operations-UUID.

Vor Versand wird derselbe aktuell ausgewählte ursprüngliche Actor mit frischer
Authority zugelassen; gespeicherte Aktivierungen sind nach Neustart nur Audit.
Neue Quellentombstones entwerten auch in-flight Writes/ACKs. Fachkonflikte bleiben
pending; automatische Transportversuche sind je externem Auslöser auf drei
begrenzt. Keine dauernde Schema-Probe- oder Wiederholungsschleife.

Poll und Ballot sind getrennte Records. Ein Abbruch unmittelbar während des
letzten Ballotsaves kann einen historischen Ballot hinterlassen, öffnet aber
keinen Poll und erzeugt keinen Termin. Eine noch nicht versandte lokale Stimme
kann nach schon synchronisiertem Abbruch als erklärter Konflikt pending bleiben;
sie verschwindet nicht. Ein exakt bereits gespeicherter Ballot lässt sich auch
nach Abbruch bestätigen. Es gibt keine behauptete atomare Cross-Record-Transaktion
oder serverseitige Mitglieds-/Erstellerrolle über diese Fachprüfungen hinaus.

## Zentraler Read, Backfill und Tokenbestätigung

Zone bleibt im Namespace movieNights. Alte Clients konsumieren dort unbekannte
Typen ohne sie zu speichern. Deshalb liest ein neuer Client vor seinem normalen
Delta einmal beide neuen Typen vollständig mit groupId-Query und allen Seiten.
Ein versionierter Marker ist an Gruppe, Database-Scope, Zone, Owner und einen
persistierten lokalen Accountnamespace gebunden. Die bestehende Accountinvalidierung
wechselt diesen Namespace; normale Gruppenwechsel starten keinen neuen Backfill.
Keine globale Token-/Datenlöschung. Token-Recovery verwendet weiterhin den
vorhandenen zielzonengebundenen einmaligen Wiederholungsweg.

Backfill wird vor dem Delta angefordert; die vollständige Basis und das danach
gelesene Delta werden vor der Übernahme zusammengeführt. Delta-Cancel und Deletes
haben Vorrang. Vollständige Abwesenheit wird nur über eine vollständig gelesene
Basis abgeglichen, ohne pending Erstanlagen zu löschen. Ein fehlender Recordtyp,
fehlender Index, eine fehlgeschlagene Seite oder ein Record-Match-Fehler ist kein
leerer Erfolg. Individuell quarantänisierte Inhalte bleiben neben Nachbarn erhalten.
Legacy/Public-Full-Snapshots enthalten denselben getrennten Pollreadstatus.

Erst der bestätigte gemeinsame Snapshotcommit markiert Backfillversion 1.
MovieNightChanges.commitToken bestätigt den neuen Zonentoken erst danach und
nach erneuter Originalkontext-/Routingprüfung. Persistenzfehler, Teilread,
Accountwechsel oder A → B → A bestätigen weder Marker noch Token; nächste
zentrale Anforderung kann denselben Read sicher wiederholen. Der vorhandene
Domainread bleibt der einzige Besitzer. eventCloudReadByGroup und
pollCloudReadByGroup halten die tatsächlichen getrennten Readresultate fest:
Termine bleiben bei Poll-Capabilityfehler lesbar, die gesamte benötigte Domain
meldet trotzdem keinen falschen Erfolg. Alte explizit injizierte lokale Reader
ohne Pollcapability bleiben kompatibel; der Live-CloudKit-Reader hat immer die
neue Capability und darf fehlendes Schema nie als Erfolg behandeln.

## CloudKit-Schema und manuelle Schritte

| Neuer Recordtyp | Feld | CloudKit-Typ / Zweck |
|---|---|---|
| MovieNightPoll | groupId | String, Queryable-Index für vollständigen gruppengebundenen Read |
| MovieNightPoll | pollId, creatorId, revision | String, kanonische lowercase UUIDs zur Identitätsprüfung |
| MovieNightPoll | createdAt, updatedAt | Date, primitive Metadaten |
| MovieNightPoll | payload | String, vollständiger Pollumschlag Schema 1 mit unverändertem verschachteltem Inhalts-/Statuspayload |
| MovieNightPollBallot | groupId | String, Queryable-Index für vollständigen gruppengebundenen Read |
| MovieNightPollBallot | pollId, memberId, revision | String, kanonische lowercase UUIDs zur Identitätsprüfung |
| MovieNightPollBallot | updatedAt | Date, Metadaten |
| MovieNightPollBallot | payload | String, vollständiger Ballotumschlag Schema 1 mit eigenem Antwortsatz |

Weitere Query-/Sort-Indizes sind für diesen PR nicht nötig. Primitive Identitäten
müssen zum vollständigen Payload und Recordnamen passen. Namen: mnp1.<base64url-
Originalgruppe>.<pollUUID> und mnb1.<base64url-Originalgruppe>.<pollUUID>.<memberUUID>.
Komponenten sind kanonisch und kollisionssicher; gleiche UUIDs anderer Gruppen
bleiben getrennt. Bestehende Event-/Response-/Presetnamen ändern sich nicht.
Private/Shared verwenden unverändert Zone und Group-Root-Parent; Public nur den
bisherigen echten Nicht-UUID-Legacyweg. Niemals Parent auf den reservierten,
noch nicht existierenden Ergebnisabend. Bekannte UUID-Gruppe ohne Route bleibt
gesperrt und weicht nicht auf Public aus.

1. Im bestehenden Container in Development genau die beiden Typen und obigen
   Felder anlegen, jeweils groupId Queryable indizieren. Vorhandene Typen/Felder,
   Zugriffseinstellungen und Containerrechte unverändert lassen. Keine Probe-Writes
   zur automatischen Schemaerzeugung ausführen.
2. Mit isolierten Testgruppen beide Typen in Private und Shared/readWrite prüfen:
   zwei Mitglieder, eigenes Zweigeräterennen, Offline/Neustart, Rücknahme/Abbruch,
   Paging, alter movieNights-Token und Capability-/Indexfehler. Public-Legacy nur
   testen, wenn tatsächlich eine solche bestehende Gruppe genutzt wird.
3. Genau diese getesteten Schemaänderungen nach Production bereitstellen;
   Feldtypen und beide Queryable-Indizes dort kontrollieren. Keine Daten löschen,
   keine Gruppenroot-/Share-/ACLänderung ausführen.
4. Passenden Production-/TestFlight-Build mit einer Testgruppe prüfen. Alte Clients
   zeigen keine Polls und können neue Recordtypen im gemeinsamen Token übergehen;
   neuer Client schließt diese Lücke durch den beschriebenen Backfill.

Hier wurde kein Schema bereitgestellt und keine Cloudberechtigung geändert.

## Isolierte Abnahme und Anschluss

Neue Tests unter filmfreaksTests/MovieNights/Polls benutzen DataSafetyResources,
kontrollierte Gates/Uhren, echte lokale Datei-/Read-backgrenzen und injizierte
Record-/Domaintransporte ohne Live-CloudKit oder TMDb. Bestehende Tests und
Projekt-/Scheme-/Signing-/Entitlement-/Deployment-/Sprach-/Concurrencydateien
bleiben unverändert. Tatsächlich ausgeführte Checks und offene native Prüfungen
stehen in VALIDATION.md des Lieferpakets und SERIES_ACCEPTANCE.md.

Manuell in Xcode: Debug/Release bauen, Polltests und gesamte bisherige Suite
ausführen. Mit isoliertem Testhost eine Umfrage anlegen, zwei eigene Ballots über
verschiedene Mitglieder speichern, einen Satz zurücknehmen und neu starten.
Mit zwei Geräten desselben Profils konkurrierende Baselines prüfen; ein Konflikt
darf keinen vereinigten Satz ergeben. Abbruch plus verspäteten Upload, fehlendes
Development-Schema/Index und Upgrade mit fortgeschrittenem Token prüfen.
Home/Kalender, unbekannte Sichtung, Bewertung und Entwurf müssen unverändert sein.
PR 04 ergänzt keine sichtbare Oberfläche; Geräte-/Accessibilityabnahme der neuen
Bedienung folgt mit PR 5. PR 5 verwendet dieselben Commands/Authorities/Resultate,
PR 6 dieselbe stabile Ergebnis-ID mit einem dann ausdrücklich bestätigten Commit.
# TMC-PLANUNG-PR 06/12 – Ergebnis ausdrücklich übernehmen

## Verbindlicher aktueller Umfang

Meilenstein B ist im Quellstand implementiert: gemeinsam Termine beantworten,
vergleichen und genau eine ausdrücklich gewählte Option als festgelegten Abend
übernehmen. Native Build-/Test-/Geräteabnahme bleibt offen. Historische Aussagen
zu noch fehlender Oberfläche oder Ergebnisübernahme beschreiben PR 04/05.

Nur das aktuell ausgewählte erstellende Mitglied mit aktuellem tatsächlichem
Schreibzugang darf entscheiden. Die letzte angezeigte Auswertung nennt Ränge,
Gleichstände und offene Antworten; auch eine nicht führende Option ist wählbar.
Vergangene Optionen werden erklärt und gesperrt, niemals zeitlich verschoben.
Die Bestätigung nennt den Zeitpunkt und: „Es entsteht ein festgelegter Filmabend.
Die Mitglieder antworten für diesen Abend erneut.“ Alle Teilnahmeantworten,
einschließlich des Erstellers, bleiben offen. Kein Ballot wird zur Zusage.

Der Abend verwendet ausschließlich resultEventID und den PR-03-Festlegungsfakt
mit dem bestehenden scheduled-Wert. Kein Film wird gewählt. Titel und Notiz
stehen vollständig als Titel + zwei Zeilenumbrüche + ursprüngliche Notiz in
event.note; nil und eine ausdrücklich leere Notiz bleiben im Plan unterscheidbar.
Operations-/Terminrevision, Urheber, Erstellungs-/Festlegungszeit und das komplette
Event sind einmal im Plan fixiert. Retry erzeugt keine neuen Fachidentitäten.
Sichtung, Abschlussdaten, Rating und Entwürfe werden nicht geschrieben.

## Zustandsmaschine und bestätigte Grenzen

| Phase | Haltbarer Nachweis und erlaubter nächster Schritt |
|---|---|
| intent | Vollständiger Plan im bestehenden Snapshot, atomarer Write und exakter Read-back vor dem ersten Claim. Noch keine verbindliche Cloudwahl. |
| claimed | Exakt beanspruchter Poll mit vollständigem Plan; Cloudgruppen benötigen tatsächlichen Serverread und bedingten Save auf dessen Version. Lokale injizierte Stores vergleichen an derselben serialisierten Actorgrenze. |
| eventCommitted | Reserviertes Event lokal neu angelegt oder exakt bestätigt, ohne Responses; derselbe Eventslot im bestehenden Dirty-Journal übernimmt die Cloudzustellung. |
| resolved | Eventzustellung und finaler Pollstand tatsächlich bestätigt; lokaler finaler Snapshot/Read-back und exakter operationsgebundener ACK vor dem Entfernen des Queuetokens. |
| intent + isRetired | Ausschließlich ausdrücklich verworfene, noch nicht beanspruchte Absicht. Audit bleibt erhalten; die alte Operation darf keinen neuen Claim beginnen. Eine neue Auswahl braucht erneute bewusste Prüfung. |
| pausiert | Konflikt, beschädigte Daten, Rechte-/Kontextverlust oder nicht belegbare Zielabwesenheit. Keine Rekonstruktion und keine automatische Neuwahl. |

MovieNightPollFinalizationPlan Schema 1 enthält Originalpoll, ausgewählte Option,
Actor, feste Zeit, aktuelle Mitglieds-IDs, Ballots, verwendete Ballotrevisionen,
vollständige Rang-/Zählauswertung und exaktes Ergebnis-Event. claimed/resolved
liegen im bestehenden statusPayload. Späte Stimmen verändern diesen Snapshot
nicht; die Oberfläche beschriftet den laufenden Stimmenbestand getrennt.
Ein verlorenes Claim-ACK wird ausschließlich durch erneutes Lesen genau dieses
Plans bestätigt. Eine andere Auswahl/Operation ist ein Konflikt, kein LWW.

Vor dem ersten fehlenden Eventcreate bindet ein weiterer bedingter Pollsave eine
deliveryAttemptID. Nur der diese Sperrmarke selbst bestätigende laufende Aufruf
darf das bisher fehlende Event neu schreiben. Eine vorhandene Ziel-ID wird nur
bei exaktem ursprünglichem Event bestätigt. Fremde, bearbeitete, abgesagte oder
abgeschlossene Ziele werden nicht überschrieben. Fehlt das Ziel nach einer
früheren Zustellungsmarke, ist „nie geschrieben“ gegenüber „später gelöscht“ nicht
belegbar: sichtbare Pause statt Wiederanlage. Das betrifft auch einen Absturz
unmittelbar nach der Marke und vor dem Eventwrite. Zwei Records/Queuesteps bilden
keine globale Transaktion; dieser konservative Fall benötigt manuelle Prüfung.

Nach Eventcommit oder finalem Pollcommit kann der nächste berechtigte aktuelle
Kontext denselben Auftrag aus dem Serverpoll fortsetzen, auch ohne ursprüngliche
lokale Datei. Vor lokaler Recovery-Veröffentlichung wird das tatsächliche
Cloudziel erneut geprüft. Bekannte lokale Zielabwesenheit wird targetRemoved;
alte Snapshots oder alte ACKs dürfen diese Sperre nicht zurücknehmen. Spätere
manuelle Eventänderungen bleiben erhalten, altes Replay pausiert.

Unbeanspruchte Auswahlen können nach ausdrücklicher Bestätigung verworfen werden.
In Cloudgruppen muss ein frischer tatsächlicher Pollread zuerst open ohne Claim
belegen; Offline-/ACK-Ungewissheit erlaubt kein Verwerfen. Lokaler IO vergleicht
nochmals Phase, Quelle und fehlendes Ziel. Eine inzwischen konkurrierende
Cloudwahl verhindert jeden späteren anderen Claim weiterhin per CAS. Retirierte
Auditzeilen verschwinden nicht aus alten oder neuen Snapshots.

Ein tatsächlich gelesener bereits bindender Servergewinner ist stärker als eine
lokale unbeanspruchte/retirierte Absicht: Die Actorgrenze kann unter frischer
Authority den exakten vorhandenen Claim übernehmen und eine unterlegene reine
Absicht als Audit retirieren. Auch ein verspätet gelesener Claim der exakt zuvor
retirierten Operation darf als vorhandener Serverfakt fortgesetzt werden; eine
retirierte Operation mit weiterhin offenem Poll darf niemals neu claimen.

## Besitzer, Zulassung und Recovery

MovieNightStore koordiniert über seinen vorhandenen Persistenceactor und seine
Taskkette. pollFinalizations sind Annahme-/Recoverybelege im selben Snapshot,
keine weitere Outbox. finalizationPlan am bestehenden Event-Journaleintrag hält
ihn vom gewöhnlichen Upsert fern. Derselbe Flush liefert beanspruchte Ergebnisse
vor möglichen konfliktbehafteten späten Ballots; Quellen-ACKs können den exakt
im Claim gebundenen Vorgänger bestätigen, ohne die Umfrage wieder zu öffnen.

Originale volle activationID, ausgewähltes Mitglied, Profilaktivierung,
Discovery-/Account-/Routingzulassung und monotone Poll-/Zielquellenleases gelten
über sämtliche Awaits bis zur lokalen Veröffentlichung und zum ACK. A→B→A
belebt nichts. Zielbearbeitung bleibt bis zur tatsächlichen Entfernung des
Übernahme-Queuetokens gesperrt. Versuche je äußerem Auslöser sind begrenzt;
fachliche Konflikte pausieren sofort. Kein Timer oder zweiter Refreshbesitzer.
Automatische Wiederaufnahme startet ausschließlich nach erfolgreichem bestehendem
Domainrefresh im passenden aktuellen Kontext. Kein Gruppen-/Profilwechsel.

Der Ergebnislink verwendet die vorhandene Fensterhandoffgrenze. Erst nach
Bewertungscheckpoint und tatsächlichem Hostende wird das aktuelle reservierte
Ziel geöffnet. Auch ein während der Übernahme neu geöffneter Ratingeditor wird
geschützt. Ein entwerteter Consumer erhält keinen späten Erfolg oder Zielwechsel.

## Datenentwicklung und CloudKit

Snapshotwrites erzeugen Version 5, Decoder lesen 1 bis 5. Version 5 verlangt das
explizite Feld pollFinalizations; alte Snapshots ohne dieses Feld bleiben lesbar.
Unbekannte/beschädigte Receiptversionen oder verschachtelte Planfelder sperren
den strikten gesamten Snapshotread ohne Write; die Originaldatei bleibt erhalten.
Poll-/Ballot-Rohdatenquarantäne und completionPayload bleiben verlustfrei.
Neue Pollstatuswerte claimed/resolved ergänzen Schema 1; unbekannte Status-/
Zusatzdaten bleiben bei Altclients schreibgesperrt. Alle aktiv planenden Geräte
müssen aktualisiert werden. Ein lokaler Downgrade von Snapshot 5 ist nicht
unterstützt; der Quellcode-Rollback ist keine Datenmigration.

PR 06 benötigt keine neuen CloudKit-Felder, Recordtypen, Indizes, Parents oder
Rechte. Der vollständige Plan und die Zustellungsmarke stehen in der bestehenden
MovieNightPoll.payload-Spalte (String, Umschlag mit statusPayload). Das Ergebnis
nutzt die vorhandenen Eventfelder einschließlich planningPayload/schedulingPayload
als String. Beide PR-04-Polltypen mit groupId Queryable und die PR-01–03-Eventfelder
müssen in der tatsächlich verwendeten Development-/Production-Umgebung bestehen.
Private/Shared behalten Gruppenroute und Group-Root-Parent; bekannte UUID-Gruppen
ohne Route erhalten keinen Public-Fallback. Kein Schema/Recht wurde geändert.

Manuell: vorhandenes Development-Schema/Feldtypen/Indizes kontrollieren, zwei
berechtigte Geräte in isolierter privater/geteilter Testgruppe aktualisieren,
unten beschriebene Rennen prüfen und erst danach dieselbe vorhandene Struktur
in Production kontrollieren. Für PR 06 gibt es keine zusätzliche bereitzustellende
Schemaänderung und keine neue serverseitige Erstellerrolle.

## Abnahme

Isolierte neue Tests decken Fachregeln, echte Actor-/Datei-/Read-backgrenzen,
Phasen/Neustart, zwei Auswahlclaims, verlorene ACKs, Zustellungsfence, verspätete
Stimmen, alte Queuetokens, unveränderte Ratings/Sichtungen, Kontextumlauf,
unbekannte Daten und das tatsächliche Rating-/Hosthandoff ab. Sie verwenden
DataSafetyResources und lokale Dienste. Ausgeführte Checks: VALIDATION.md im
Lieferpaket; keine native Ausführung wird behauptet.

Geräteabnahme: Umfrage mit Gleichstand/offenen Antworten erstellen; bewusst
nicht führende Option wählen; Bestätigung prüfen; alle Responses offen, explizite
Festlegung trotz Absage, genau ein Event mit reservierter ID in Kalender/Home.
Zwei Geräte wählen verschiedene Optionen; genau ein Claim gewinnt. Doppeltap,
Offline/Retry, Neustart an jeder Phase, verlorene Claim-/Event-/Final-ACKs,
pending Eventsave, späten Ballot, entfernte/abgesagte Quelle, fremde Ziel-ID,
später bearbeitetes/gelöschtes/abgeschlossenes Ziel und A→B→A prüfen. Ein offener
Ratingeditor muss beim Ergebnislink erst tatsächlich gesichert/geschlossen sein.
Schmales iPhone, Split View, Accessibilityschrift, VoiceOver, Hell/Dunkel und
Reduce Motion mitprüfen. Native Unit-/UI-Suite sowie Debug/Release bleiben offen.

