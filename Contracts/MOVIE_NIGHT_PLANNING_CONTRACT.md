# TMC-PLANUNG – Terminrevisionen, Bearbeiten und bewusstes Festlegen

## TMC-PLANUNG-PR 12/12 – lokaler Filteranschluss und Serienstand

Die gemeinsame lokale Filmauswahl bietet nun Genre, maximale Laufzeit und
bewusst aktiviertes Streaming mit expliziter gültiger Region, Anbietern und
Angebotsarten. Die vollständige Wahrheit, Cache-/Frische-/Batchgrenze und
Roulettebindung stehen in MOVIE_NIGHT_SELECTION_FILTER_CONTRACT.md. Diese
flüchtigen Kriterien ersetzen weder aktuelle Filmzulässigkeit noch die vorhandene
gezielte PR-01-Schreibannahme. Gewählte ausgeblendete UUIDs bleiben prüfbar
erhalten; Filterwechsel schreiben keinen Filmabend und entfernen keine Wahl.

Ein persönlicher Geräteanbieter ist nur eine ausdrücklich kopierbare Vorauswahl.
Weder Providerfilter noch Roulette behaupten Gruppenabos oder schreiben Sichtung,
Bewertung oder Entwurf. Veröffentlichen/Übernehmen und der bestehende ausdrückliche
Abschluss behalten ihre eigenen bestätigten Commit-/Recoverygrenzen. Der
Backlogtransfer bleibt ausschließlich beim Abschluss und behält die Movie-ID.

Die Serie PR 01–12 ist im Quellstand abgeschlossen. Frühere offene Anschlusspläne
darunter sind historische Stände. Native vollständige Regression, Development-/
Production- und Mehrgeräteabnahme bleiben bis zu tatsächlicher Ausführung offen;
aktueller durchgehender Weg steht in SERIES_ACCEPTANCE.md und
PR_NOTES/TMC_PLANUNG_PR12.md. PR 12 ergänzt keine Payload-/Snapshot-/Journalversion,
CloudKit-Spalte, Recordtypen, Indizes, Parents oder Rechte. Die bestehenden
planningPayload/schedulingPayload/completionPayload- und answerContextPayload-
Strings sowie Activity.editPayload bleiben Voraussetzung in der jeweiligen
Umgebung. UUID-Gruppen ohne bestätigte Route erhalten keinen Public-Fallback.
Alle aktiv planenden Geräte aktualisieren; Quellrollback ist keine Datenmigration.

## TMC-PLANUNG-PR 09/12 – Filmübernahme bei unverändertem Termin

Eine Filmabstimmung übernimmt ausschließlich ihren festgehaltenen ausgewählten
Film in denselben bereits vorhandenen Zielabend. Der vorhandene PR-01-Eventpatch
bleibt zuständig. Filmwahl verändert keine Termrevision, keine Teilnahmeantwort
und keine gültige ausdrückliche Festlegung. Unberührte neue Notizen werden auf
dem aktuellen Event erhalten. Completion/Quarantäne und angenommene
Abschlussarbeit bleiben endgültige Sperren; kein Planungsschritt schreibt
Sichtung, Bewertung, Entwurf, Film-/Backlogbestand oder Roulette-Preset.

MovieNightPlanningState Schema 2 ergänzt movieRevisionID und die erhaltenen
filmSelectionOperations. MovieRevision schützt auch einen Filmwechsel A → B → A;
die Operationshistorie bestätigt eine alte tatsächlich erfolgte Pollanwendung
nach späteren manuellen Film-/Terminänderungen, ohne sie zurückzusetzen.
Normale Planungsaufträge erhalten diese Nachweise. Bekannte Schema-1-Bestände
bleiben lesbar; unbekannte/defekte neue Daten bleiben erhalten und schreibgesperrt.
Snapshot 5 sowie vorhandene planningPayload-Stringspalte bleiben bestehen.

Claim und Eventpatch haben getrennte bestätigte Grenzen. Vor Eventpatch werden
aktuelle Film-/Termbaseline, Actor, Zulassung und tatsächlicher Quellenbestand
erneut geprüft. Bei Konflikt bleibt das beanspruchte Ergebnis sichtbar. Eine
ausdrückliche frische Zulassung bindet nur eine neue Baseline für denselben Film
und Abend; ein gelöschter/abgeschlossener Abend wird nicht rekonstruiert. Der
Cloudclaim allein verändert den lokalen Abend noch nicht. Dessen Eventcommit
verlangt einen tatsächlichen Cloudzielread mit erhaltenem Operationsnachweis
und bestätigte lokale Übernahme; das bestehende haltbare Aktivitätsjournal
bleibt zuständig. pendingFilmApplication sichert eine erneute ausdrückliche
Zulassung vor dem Cloudauftrag im selben Annahmebeleg. Der
vollständige Ablauf, Payloadversionen, CloudKit-Grenzen und Historie sind im
MOVIE_NIGHT_POLL_CONTRACT.md beschrieben. Keine neue globale Transaktion oder
Cloudrolle wird behauptet; bestehende Account-/Routing-/Aktivierungsgrenzen gelten.

## Anschluss TMC-PLANUNG-PR 04/12

Gemeinsame Terminabstimmungen sind eine getrennte Poll-/Ballotdomain im selben
MovieNightStore. Sie verwenden weder MovieNightEvent noch MovieNightResponse und
erzeugen keinen Termin oder Aktivität. Die vorhandenen Planungs-/Antwort-/
Festlegungsregeln bleiben unverändert. Snapshotversion ist jetzt 4 mit echtem
Rückwärtsguard 1 bis 4; bestehende Abschluss-/Planningreceipts bleiben geschützt.
Zentrale Read-/Tokenbestätigung und neue zwei Recordtypen sind ausschließlich im
MOVIE_NIGHT_POLL_CONTRACT.md beschrieben. PR 5/6 folgen getrennt.

## TMC-PLANUNG-PR 03/12 – Meilenstein A

Stand: 24.10.2026. PR 01–03 sind im Quellstand implementiert: bearbeiten,
revisioniert erneut antworten und bewusst festlegen. Aussagen darunter zu einer
erst folgenden Festlegung sind historisch. Umfragen und PR 04–12 bleiben offen.

### Status und Teilnahme

Die Raw-Values open, scheduled, cancelled bleiben unverändert. Die gemeinsame
reine Regel MovieNightEffectiveResponses.status verwendet weiterhin ausschließlich
effektive Antworten aus PR 01. Antworten, Refreshs und Mitgliedswechsel erzeugen
keinen zusätzlichen Eventstatuswrite; keine View besitzt eine konkurrierende Regel.

| Situation | Ergebnis |
|---|---|
| Abschluss vorhanden, auch unlesbar | Endgültige Abschlussphase bzw. Quarantäne; keine Planungsaktion |
| Abgesagt | Abgesagt; kein Wiederöffnen durch Festlegung |
| Gültige ausdrückliche Festlegung für genau den aktuellen Termin | Festgelegt, intern scheduled, unabhängig von Antworten und Mitgliedswechsel |
| Kein gültiger ausdrücklicher Fakt | Automatisch Geplant nur bei mindestens einem aktuellen Mitglied und ausschließlich gültigen Zusagen; sonst Vorschlag |
| Unbekanntes/beschädigtes Festlegungsfeld | Erhalt und sichtbarer Fehler; widersprüchliche Mutationen gesperrt |

Home, Kalender und Details verwenden denselben Fakt und dieselben gültigen
Teilnehmerzahlen. Vier Zusagen und eine Absage bleiben nach Festlegung vier
Zusagen und eine Absage. Die eigene Antwort bleibt bis zum Abschluss änderbar.
Ein fremdes gewöhnliches open entfernt den Fakt nicht. Alte scheduled-Bestände
ohne neues Feld bleiben lesbar, ohne Festlegenden oder Zeitpunkt zu erfinden.
Die bisherigen Fokus-/Beginnfenster und der ausdrückliche Abschluss bleiben gleich.

### Versioniertes Feld und Rücknahmebeleg

Das optionale Eventfeld schedulingPayload verwendet die vorhandene verlustfreie
MovieNightPlanningPayload-Hülle. Nur Abwesenheit ist Legacy. Vorhandenes null,
falsche Typen, unbekannte Versionen/Zusatzschlüssel und beschädigte Strings sind
keine Abwesenheit. MovieNightSchedulingState Schema 1 enthält:

| Feld | Typ/Bindung |
|---|---|
| schemaVersion | Integer, genau 1 |
| kind | established oder released |
| term | Vollständiger PR-01-Terminbezug: Gruppe, Event, Revision, Unixmillisekunden |
| operationID | UUID des ursprünglichen Planungsauftrags |
| memberID / memberName | UUID des aktuellen Vorschlagenden / Name im Ausgangsstand |
| changedMilliseconds | Int64-Unixmillisekunden der Aktion |

Nur established mit exakt passendem aktuellem Termin ist ein Festlegungsfakt.
released enthält keinen solchen Fakt; es belegt die zulässige Rücknahme. Dadurch
entfernt ein alter Produzent ohne Kenntnis des Felds keine Festlegung. Der Marker
bleibt im bestehenden Feld, Snapshot, Receipt und Journal; keine zweite Sammlung.
Snapshotversion 3 und Receiptschema 1 bleiben additiv kompatibel. Alte Commands
ohne das optionale scheduling decodieren weiterhin. Lesen migriert/schreibt nichts.

### Aktionen und bestätigte Grenzen

Nur das ausgewählte aktuelle tatsächliche vorschlagende Mitglied darf festlegen
oder lösen. Originale volle activationID, Profil-/Mitgliedsaktivierung, Quellenlease
und Discovery-/Account-/Routinggenerationen bleiben vor/nach Awaits verbindlich.
A→B→A belebt nichts. Die lokale Actorprüfung ist keine CloudKit-Adminrolle und
keine behauptete serverseitige Featureberechtigung.

MovieNightEventChange.scheduling ist eine typisierte reine Festlegen-/Lösenabsicht;
gleichzeitige Inhalts-/Status-/Datumspatches sind gesperrt. establish/release nutzen
die vorhandene apply-Pipeline. Der originale Fachbaselinevergleich enthält jetzt
zusätzlich schedulingPayload. Ein frischer Server-Change-Tag ersetzt ihn nicht.
Der ausdrückliche Lösenauftrag erfasst den aus aktuellen effektiven Antworten
berechneten automatischen Zustand. Jede spätere Antwort wird weiterhin lesend
neu projiziert. Einstimmige Zusagen können den Abend automatisch Geplant halten.

Echte Verschiebung, Absage und Wiederöffnung eines abgesagten Bestands entwerten
einen vorhandenen bekannten Fakt mit released-Beleg. Rückverschieben belebt weder
Fakt noch Antworten. Film/Notiz erhalten die Festlegung. Unlesbare Daten sperren
Eventänderung, Bearbeitung und Löschen; unabhängige eigene Antworten bleiben
möglich. Abschluss bleibt unabhängig endgültig und verlustfrei erhalten.

Die bisherigen unterscheidbaren MovieNightPlanningOutcome-Ergebnisse gelten
unverändert. Lokal angenommen verlangt atomaren Snapshotwrite, exakten Read-back
und Recoverybeleg. Ein ungeklärter IO-Fehler hält denselben Command samt Operations-ID
für Speicherung prüfen fest. Identischer Retry/Doppeltap erzeugt keine zweite
Aktivität. Alte ACKs entfernen keine neuere Arbeit; Neustart nutzt dieselbe Recovery.
Ein alter Lösenauftrag scheitert an einer inzwischen neueren Fachbaseline.

Die Bestätigung ersetzt inline den Inhalt beider bestehenden Detailhosts. Sie
zeigt unabhängige Teilnehmerzahlen, erklärt fehlende stellvertretende Zusagen
und beim Aufheben die mögliche weitere automatische Planung. Editor, Bestätigung
und Abschlussformular schließen sich gegenseitig aus. Keine neuen Tabs, Stores,
Sheet-/Refreshbesitzer oder Sichtungs-/Rating-/Entwurfswrites. Native Controls,
natürliche Höhen und die bestehenden DisplaySettings bleiben erhalten.

Je angenommener Aktion entsteht eine Aktivität im atomaren Planungsbeleg.
MovieNightSchedulingActivity verwendet Schema 2 im bestehenden editPayload und
denselben statusChanged-Kind. Schema 1 für Bearbeitungen bleibt explizit erhalten.
Unbekannte Aktivitätswerte werden verlustfrei erhalten und generisch erklärt.

### Manuelle CloudKit-Schritte für PR 03

| Recordtyp | Neues Feld | Typ | Queryindex |
|---|---|---|---|
| MovieNightEvent | schedulingPayload | Optional String, JSON Schema 1 | Kein neuer Index |

Keine neuen Recordtypen, Pflichtwerte, Rollen oder Rechte. Event-UUID, private/
shared Gruppenroute und Group-Root-Parent bleiben gleich. Bekannte UUID-Gruppen
ohne bestätigtes Routing weichen nie in Public aus. Die PR-01-Felder, editPayload
aus PR 02 und completionPayload müssen bereits bestehen.

1. Im vorhandenen Container **Development** an MovieNightEvent genau schedulingPayload
   als optionalen String ergänzen und speichern. Keine anderen Felder/Indizes/Rechte
   oder Datenbestände ändern.
2. Mit isolierten privaten/geteilten Gruppen und bestehendem Legacyweg Festlegen
   bei Absage/offenen Antworten, Antworten danach, Lösen, Verschieben/Rückverschieben,
   Cancel/Reopen, Offline-Neustart, zwei Geräte und parallelen Abschluss prüfen.
3. Genau diese additive Änderung nach **Production** bereitstellen, Stringtyp
   kontrollieren und den passenden Production-/TestFlight-Build prüfen. Keine
   Bestände löschen oder neu anlegen.
4. **Alle aktiv planenden Geräte aktualisieren.** Alte Clients bedienen Festlegung
   und Rücknahme nicht zuverlässig, zeigen generische Aktivitäten und können bei
   Vollsnapshotwrites neue Felder verlieren. Ein Downgrade ist keine geschützte
   Migration; es gibt keine serverseitige Featuregarantie.

Hier wurde kein Schema bereitgestellt oder Recht geändert. Eventwriter erhalten
das Feld auch bei normalen Writes und Abschluss, prüfen originale Fachbaseline
und bedingten Save. Vollständige Eventfingerprints/Abschlussleases enthalten das
additive Feld automatisch und erkennen geänderte Planung. Transfer-/Ratingregeln
bleiben unverändert. Fieldlose Reads sind keine Rücknahme; opaque Werte werden
nicht geleert. Fachkonflikte bleiben pending ohne automatisches Rebase.

### Abnahmegrenzen

Neue Scheduling-Tests ergänzen isolierte Fachregeln, echte Snapshot-/Journal-/
Read-back-/ACK-/Neustartgrenzen, IO-Fehler, Kontextkonkurrenz, Cloudrecord-Fakes,
Abschlussfingerprints und Präsentationsmodelle. Bestehende DataSafetyResources
und lokale Dienste verhindern produktive Datei-/Defaults-/Cloud-/TMDb-Zugriffe.
Vorhandene Assertions/Timeouts werden nicht abgeschwächt. Ausgeführte statische
und Installerchecks stehen in VALIDATION.md im Paket. Ohne Swift/Xcode/Simulator
bleiben Debug/Release, native Unit-/UI-Suite und Geräte-/VoiceOverabnahme offen.

## Präzisierung der Testgrenzen – PR-02-Testnachtrag 02

Planungsaktivitäten sind Bestandteil der vollständigen Belege unter
MovieNightCloudDirtyJournalEntry.planningRecords[].activity des .event/.save-
Eintrags. Das gewöhnliche activity-Feld bleibt dafür nil. Der vorhandene Sender
liest diese Belege vor dem passenden ACK. Tests verlangen die exakte ursprüngliche
Gruppe, Event-ID, Operations-ID, Actor, Pendingzustand und vollständige Aktivität;
ein zusätzliches eigenständiges Activityjournal ist kein Annahmenachweis.

Der vorhandene Snapshotcodec bleibt unverändert bei Double-Unixsekunden.
Deterministische Fixtures verwenden exakt darstellbare Sekundenbruchteile.
Tests beliebiger Bruchteile vergleichen nach dem ersten bestätigten Diskread
exakt gegen diesen tatsächlich gespeicherten Ausgangswert und verlangen dessen
unveränderten Erhalt durch alte Snapshots, Neustart und Retry. Zusätzlich bleibt
der Millisekundenwert gegenüber der Eingabe gleich. Das ist keine globale
Gleichheitstoleranz oder Änderung der bisherigen Commit-/Datenerhaltungsregeln.
Beide gemeldeten Assertions bleiben fachlich erhalten; Appcode und Datenformate
werden durch diesen Testnachtrag nicht geändert.

## TMC-PLANUNG-PR 02/12 – Bearbeiten im vorhandenen Detailhost

Stand: 23.10.2026. PR 01/02 sind im Quellstand implementiert. Die nachfolgenden
PR-01-Speicher-/Revisions- und Zulassungsgrenzen bleiben verbindlich; dessen
frühere Aussagen zu einer erst folgenden Oberfläche sind historisch. Keine
manuelle Festlegung, Umfragen, Erinnerungen oder automatische Nachrichten.

### Einstieg, Felder und Lebensdauer

`Filmabend bearbeiten` liegt in beiden bestehenden Detailhosts: eingebettete
Clubroute und Kalender-/Aktivitätssheet. Nur das aktuell ausgewählte tatsächliche
vorschlagende Mitglied erhält den Einstieg. Der Editor ersetzt inline den
Detailinhalt; die Filmauswahl liegt im selben Navigationsstack. Kein neuer Stack,
Modalhost, Domainstore, Refresh, Poller oder Ratingentwurf. Abschlussformular und
Editor sind gegenseitig ausgeschlossen. Film bewerten verwendet weiterhin den
bestehenden Handoff und die tatsächlichen Sheet-onDismiss-Grenzen.

Abschlussdaten, Quarantäne, entfernte Quellen, unfertige angenommene Abschluss-
absichten und unlesbare Workflowjournale geben keine Bearbeitung frei. Abgesagte
Events müssen zuerst ausdrücklich wieder geöffnet werden. Bereits begonnene,
noch nicht abgeschlossene Abende dürfen auch auf einen vergangenen Start
korrigiert werden. Der Hinweis dazu bestätigt weder Durchführung noch Sichtung.

Das flüchtige `MovieNightEditFormModel` hält volle Originalaktivierung, Mitglied,
Präsentationsidentität und originale Discoveryzulassung. Kurzlebige Schreib-
autoritäten ersetzen diese zusätzliche Originalprüfung nicht. Gruppen-/Profil-/
Mitglieder-/Routingrundläufe entwerten Rechte. Eingaben bleiben im Originalformular
sichtbar, soweit der übergeordnete Navigationsbesitzer die Route noch zeigt; sie
werden nie einer anderen Gruppe zugeordnet. Schließen und blockierter Sheet-Swipe
bieten Verwerfen/Weiter bearbeiten. Während des Commits sind Felder und Schließen
gesperrt. Es gibt kein neues dauerhaftes allgemeines Entwurfsfeature.

Start einschließlich Uhrzeit, kompletter Filmbezug und originale Notiz werden
vorbefüllt. Die kleinen gemeinsamen Startfelder werden auch beim Vorschlagen
verwendet; der adaptive Datumspicker behält seine bisherigen Completion-Defaults.
Unberührte optionale Werte bleiben exakt erhalten. `unchanged`, `remove` und `set`
bleiben verschieden, auch bei alter leerer Notiz. Rückgängig gemachte Eingaben
ergeben No-op ohne Vorgang, Aktivität oder Queueeintrag.

Neue Filmquellen stammen nur aus der aktuell geladenen Originalgruppe und dem
`MovieRouletteBacklogIndex`. nil/leere/Whitespace-Legacygruppen folgen dessen Regel;
gleichzeitig gesehene oder mehrfache UUIDs sind ausgeschlossen. Die API-Sourcelease
benutzt denselben reinen Katalog. Lokale Suche nach Titel/Jahr, kleine Poster,
vollständige Titel/Jahre und ausdrücklich benannter Auswahlstatus benutzen die
vorhandene Bildpipeline. Keine TMDb-Suche oder Vollanreicherung. Ein alter
entfernter/gesehener Bezug bleibt erklärt sichtbar und unverändert speicherbar;
eine Referenz rekonstruiert niemals einen Film. Ein neuer Ersatz hat ab Auswahl
eine zusätzliche Quellenlease. Entfernen/Wiedereinsetzen belebt sie nicht. Die
bisherige API prüft Originalgruppe, Quelle und Storebaseline am letzten Commit.

### UI-Zustände und bestätigte Grenzen

Vor Speichern stehen ursprünglicher/geänderter Termin und der Umfang:
**Alle müssen für den neuen Termin erneut antworten** bei echter Terminänderung;
ansonsten bei Film/Notiz **Die bisherigen Teilnahmeantworten bleiben bestehen**.
Keine automatische Zusage des Bearbeitenden. Details, Teilnehmer, Kalender und
Home verwenden die eine unveränderte PR-01-Projektion. Ungültige Altantworten
heißen ausdrücklich **Erneut antworten**.

| Zustand | Verhalten |
|---|---|
| Unverändert/ungültige neue Quelle | Speichern deaktiviert; kein Auftrag. |
| Gültige Änderung | Patch, Baseline, Zeitpunkt und stabile Operations-ID werden vor dem Await erfasst. |
| Wird gesichert | Kein zweiter Write durch Doppeltap; Felder/Schließen gesperrt. |
| confirmed | Nach bestätigter APIrückgabe zurück zu Details mit Gespeichert. |
| acceptedPendingSync | Zurück zu Details mit Lokal gespeichert – Synchronisierung ausstehend; kein behaupteter Cloud-ACK. |
| storageFailure | Eingaben und exakt derselbe Command bleiben eingefroren; Speicherung prüfen liest/sichert dieselbe ID erneut. Möglicherweise geschriebene Bytes erteilen kein Recht auf einen neuen Auftrag. |
| Fremde Änderung/conflict | Eingaben bleiben erhalten; aktueller Storetermin, Film, vollständige Notiz und Status erscheinen separat. Speichern bleibt gesperrt. |
| Diesen Stand als Ausgangslage übernehmen | Erst diese ausdrückliche Aktion übernimmt die gezeigte Baseline und erhält nur ausdrücklich geänderte Felder. Danach erneut prüfen und separat speichern. Abschluss/Absage/Quarantäne erteilen kein Rebaserecht. |
| Fehlende Berechtigung/ungültiger Kontext | Verständliche Meldung, kein Erfolg und keine automatische Gruppen-/Profilwahl. |

Kein automatisches Rebase. Das Vergleichspanel nennt ausdrücklich den aktuellen
**Storestand**, keinen garantiert frischen Serverread. Haltbar angenommene
Cloudkonflikte bleiben beim vorhandenen Journal/Syncfehler sichtbar. Der Editor
erfindet keinen ACK oder konfliktfreien Serverstand und startet keine Kaskade.

Der Abschlusskoordinator veröffentlicht jetzt Änderungen seiner laufenden Aufträge;
keine Ablaufregel ändert sich. Der Editor beobachtet dies lesend. Formularwerte
lesen keine Workflowdatei aus `body`. Strikte Workflowprüfung bleibt bei Öffnen,
ausdrücklicher Konfliktprüfung und der bisherigen APIannahme. Ergebnis-/Journal-
meldungen erneuern den lesenden Zustand. Eine extern unbemerkt beschädigte Datei
wird spätestens an der strikten Schreibgrenze gesperrt, niemals als leer gelesen.

### Additive Aktivitätscodierung

Ein angenommener Patch erzeugt weiterhin genau eine Aktivität mit seiner
Operations-ID im selben atomaren Snapshotcommit. No-op/Retry/Doppeltap erzeugen
keine zweite Aktivität. Der Raw-Value `statusChanged` bleibt bestehen; reine
Absage/Wiederöffnung behält ihre bisherigen Texte. Inhalts-/Terminänderungen
ergänzen optional `editPayload` in der verlustfreien `MovieNightPlanningPayload`-
Hülle. Das String-JSON in Schema 1 enthält:

| Feld | Inhalt |
|---|---|
| schemaVersion | Integer, genau 1 |
| eventID / groupID | Exakte Event-UUID / Gruppe |
| previousStartMilliseconds | Optional Int64; alter Unixmillisekundenstart nur bei echter Verschiebung |
| newStartMilliseconds | Int64; muss zum eventStart derselben Aktivität passen |
| changedMovie / changedNote | Bool; tatsächliche Änderung des jeweiligen Felds |

Fehlend ist Legacy ohne erfundene Details. Vorhandenes null, falsche Typen,
unbekannte Versionen/Zusatzschlüssel oder inkonsistente IDs bleiben in Snapshot,
Receipts und Dirty-Journal erhalten. Renderer zeigen generische Aktualisierung
mit Erklärung. Die Cloudfeldgrenze bewahrt unbekannte Strings exakt und weist
nicht als String übertragbare Quarantänewerte ab. Keine leeren Ersatzwerte.

Detailhinweis, volle Aktivität und Homeaktivität zeigen Inhaltsänderungen; bei
Verschiebung alten/neuen vollständigen Start in der Anzeigezeitzone und erneute
Antwortpflicht. Texte wachsen natürlich. Äußere Snapshotversion 3 und Receipt-
version 1 bleiben unverändert; ältere Daten ohne das optionale Aktivitätsfeld
bleiben lesbar. Keine Migration, kein Rewrite beim Lesen, keine zweite Sammlung.

### Manuelle CloudKit-Schritte für PR 02

Am vorhandenen Typ **MovieNightActivity** genau **editPayload**, optionaler
**String**, ergänzen. Kein neuer Typ, Pflichtwert oder Queryindex. Aktivitäts-UUID,
Gruppenroute und Root-Parent bleiben unverändert; kein Public-Fallback bei
fehlendem Routing bekannter UUID-Gruppen und keine Rechteänderung.

1. In **Development** das Feld ergänzen und speichern. Die PR-01-Felder
   MovieNightEvent.planningPayload / MovieNightResponse.answerContextPayload und
   die vorhandene Completionvoraussetzung müssen bereits eingerichtet sein.
2. Mit isolierten privaten/geteilten Gruppen Termin-/Informationsänderung,
   Altaktivität ohne Feld, Sync ausstehend/Retry und zwei konkurrierende Geräte
   prüfen. Legacyrouten behalten ihre bisherigen Grenzen.
3. Nur diese additive Änderung nach **Production** bereitstellen, den Stringtyp
   kontrollieren und den passenden Production-/TestFlight-Build prüfen. Keine
   Bestände löschen oder neu anlegen.

Ältere Clients erkennen den unveränderten Aktivitätstyp und zeigen generisch
aktualisiert. Sie ignorieren Details/erneute Antwortdarstellung; ihre lokalen
Vollsnapshotwrites können unbekannte Felder verlieren. Ein Downgrade ist keine
geschützte Migration. Die unten beschriebenen Grenzen alter Terminwrites gelten
zusätzlich. Hier wurde kein Schema bereitgestellt.

Neue isolierte Tests unter MovieNights/Editing prüfen Felder/No-op, Originalrechte,
Quellen, fremde Edits/Abschlüsse, echte Write-/Read-back-/Journalgrenzen, Neustart,
Aktivitäten, Datenerhalt und Layout. Neue UI-Tests nutzen die bestehende isolierte
Shell-Fixture, beide echten Hosts und anschließenden Abschluss/Rating-Handoff.
Bestehende Tests/Timeouts und sämtliche Projekt-/Build-/Concurrencyeinstellungen
bleiben unverändert. Ausgeführte statische/Paketchecks und offene native Schritte
stehen in VALIDATION.md des Pakets und SERIES_ACCEPTANCE.md.

## Grundlage aus TMC-PLANUNG-PR 01/12 – Terminrevisionen und Antwortgültigkeit

Stand: 23.10.2026. Implementiert sind ausschließlich die Revisions-, Schreib-,
Persistenz-/Syncgrenzen und die lesenden Anschlüsse dieses PRs. Kein neuer
Bearbeitungsdialog, keine ausdrückliche Festlegung und kein Abstimmungsmodell.
Die acht TMC-CLUB-ALLTAG-PRs und ihre Rating-/Entwurfs-/Abschlussverträge gelten weiter.

## Eine Terminidentität

`MovieNightTermIdentity` enthält Schema 1, exakte Gruppe, Event-UUID, optionale
Revisions-UUID und `startMilliseconds` als Int64-Unixmillisekunden. Der tatsächliche
Zeitpunkt wird vor einem neuen Terminwrite auf diese Millisekunden kanonisiert.
JSON, Foundation-Date und CKRecord-Date ergeben damit denselben Bezug. Unterschiede
unterhalb dieser dokumentierten Präzision gelten als derselbe Zeitpunkt.
Zeitformat, Kalenderdarstellung und Anzeigezeitzone sind keine Revision.

Das optionale `MovieNightEvent.planningPayload` ist ein JSON-String in einer
verlustfrei codierenden Hülle. Schema 1 enthält `schemaVersion`, `term` und
`operationID`. Neue Vorschläge erhalten ausdrücklich eine eindeutige Terminrevision.
Jede echte Startänderung erhält als neue Revision die UUID ihrer stabilen
Änderungsoperation. Hin- und Rückverschieben erzeugt zwei verschiedene Revisionen.
Eine gespeicherte automatische Planung wird dabei offen; eine ausdrückliche
Absage bleibt abgesagt. Alle bisherigen Zu- und Absagen, einschließlich der
Antwort des Ändernden, zählen für den neuen Termin nicht mehr.

Film und Notiz ändern nur Informationen. Eine solche Änderung behält die
Terminrevision und erhält eine neue Operations-ID. Ein Legacy-Event kann dafür
ein Payload mit weiterhin **nil** als Terminrevision bekommen: Seine ungebundenen
alten Antworten bleiben bis zur ersten tatsächlichen Verschiebung kompatibel.
Identische Werte erzeugen weder neue Payloads noch Zeitstempel, Aktivitäten,
Persistenzwrites, Receipts oder Cloudaufträge. Optionale Felder verwenden getrennt
`unchanged`, `set(value)` und `remove`.

## Antwortbezug und reine Projektion

`MovieNightResponse.answerContextPayload` ist ebenfalls ein optionaler JSON-String.
Schema 1 enthält `schemaVersion`, `operationID`, `term`, `userID`, `decision` und
`responseMilliseconds`. Der Bezug bindet Mitglied, Entscheidung und Antwortzeit
zusätzlich an den Termin. Das verhindert, dass ein späterer Changed-Keys-Upload
eines alten Clients ein auf dem Server erhaltenes neues Kontextfeld für eine
andere alte Antwort verwendet. `respondedAt` entscheidet niemals über Termingültigkeit.

| Gespeicherter Bezug | Wirksames Ergebnis |
|---|---|
| Kein Response-Record | Offen |
| Legacy-Event ohne eindeutige Terminrevision und alte ungebundene Antwort | Kompatibel aktuell; `pending` bleibt offen |
| Vollständig passender neuer Antwortkontext | Aktuelle Zu-/Absage bzw. ausdrücklich offen |
| Fehlender Bezug nach echter Terminrevision, abweichende Revision/Gruppe/Event/Start oder inkonsistenter Antwortinhalt | Erneute Antwort nötig; effektiv offen |
| Unbekannte/beschädigte vorhandene Planungs- oder Antwortpayload | Erhalten, gesperrt bzw. erneute Antwort nötig |

`MovieNightEffectiveResponses` ist die eine IO-freie Regel. Details,
Teilnehmerpillen, Kalenderzeilen und ClubHome benutzen sie. Aktuelle Mitglieder
begrenzen sämtliche Zählungen; entfernte Mitglieder bleiben historisch gespeichert.
Die automatische Einstimmigkeitsregel wird nun **lesend** aus wirksamen Antworten
projiziert: mindestens ein aktuelles Mitglied und alle aktuell dabei ergeben
Geplant. Andernfalls Vorschlag. Abgesagte/abgeschlossene Events behalten ihre Phase.
Antworten erzeugen deshalb keinen zusätzlichen konkurrierenden Statuswrite am
Event. Der rohe Status bleibt für Altdaten, Absage und Abschluss erhalten.

`ClubHomeMovieNightInput` und `ClubHomeMovieNightResponseInput` behalten beide
Payloads. Der Builder erhält keine Stores, Dateien oder Netzwerkdienste. Sein
Eventinput bleibt unverändert; `effectiveStatus` ist eine zusätzliche reine
Darstellung. Die bisherige Fokusregel und ihre Zeitgrenzen bleiben unverändert.
Home und Offene Antworten navigieren ausschließlich zu den bestehenden Details;
es gibt dort keinen eventId-only-Antwortwrite. Erst der ausdrücklich angezeigte
Detailtermin wird vor der asynchronen Zulassung als Baseline erfasst.

## Storegrenzen und ursprüngliche Rechte

`MovieNightEventChange` enthält Schema, stabile Operations-ID, vollständige
fachliche Eventbaseline, optionalen Startpatch und getrennte optionale Feldpatches.
`status` erlaubt den bestehenden Absage-/Wiederöffnenpfad; `scheduled` kann darüber
nicht manuell gesetzt werden. Baselinevergleich prüft Identitäten, kanonische
Zeitpunkte, Vorschlagende, Film, Notiz, Status und beide Payloads. Ein älterer
Benutzerauftrag kann auch mit frisch gelesenem Cloud-Change-Tag keinen fremden
Stand überschreiben. Unberührte Cloudfelder bleiben am gefetchten Record.

`MovieNightAnswerChange` enthält den ausdrücklich dargestellten Termin,
Operations-ID, eigenes Mitglied, Entscheidung und die zuvor dargestellte eigene
Antwort. Der Termin wird nach einem Await nicht im Store neu gebunden. Ein
veralteter Button ergibt Konflikt und verlangt erneute Bestätigung.
Die eventId-only-Kompatibilitätseinstiege `updateEvent`/`setResponse` bleiben
quellkompatibel, liefern aber geschlossen `invalidContext`; sämtliche produktiven
Aufrufer verwenden die typisierten Grenzen.

`MovieNightPlanningAuthority` verwendet ausschließlich die vorhandenen Movie-,
User-, Night- und Gruppenbesitzer. Sie erfasst den vollständigen
`MovieRatingWriteContext` einschließlich activationID, die Usergruppenaktivierung,
das ausgewählte tatsächliche Mitglied, Night-Aktivierung und das aktuelle
Discoveryticket mit Anfrage-/Account-/Routinggeneration. Nach Awaits werden diese
erneut geprüft. Gruppen-, Profil-, Mitglieder- und Routingrundläufe entwerten
Rechte dauerhaft; A → B → A verleiht nichts zurück. Eine Quellenlease entwertet
auch Entfernen/Wiedereinsetzen des Events oder einer ausdrücklich neu gewählten
Backlog-Filmquelle. Historische unveränderte Filmreferenzen rekonstruieren nichts.

Nur das aktuelle vorschlagende Mitglied darf Inhalte ändern. Jedes aktuelle
Mitglied darf seine eigene Antwort abgeben. Das sind lokale Fachprüfungen, keine
CloudKit-Administratoren oder Serverrollen. Live benutzt dieselbe aktuelle
Discovery-, Account-/Root- und Shared-readWrite-Prüfung wie der Abschlussdienst.
Ein ungeklärter oder verlorener Zugang verleiht keine Offline-Sonderrechte.
Nach bestätigter Zulassung angenommene Arbeit überlebt einen späteren Netzausfall
als Sync ausstehend. Es gibt keine automatische Gruppen-/Profilwahl.

## Haltbare Annahme und Ergebnisse

Der bestehende `MovieNightLocalPersistence`-Actor bestätigt in einem nicht
reentranten Turn Read, Baseline, Patch, atomaren Write und exakten Byte-Read-back.
Die vorhandene Store-Persistence-Tail ordnet normale Snapshots, Planungswrites,
Abschlusswrites und ACK-Housekeeping. Ein Read-back-Fehler kann bereits
geschriebene Bytes hinterlassen; derselbe Auftrag ist dann durch erneuten strikten
Read wiederholbar, ohne zweite Aktivität oder neue Revision.

Das bestehende Snapshotformat 1–3 bleibt lesbar; die äußere Version bleibt 3.
Additiv kommt `planningRecords: [MovieNightPlanningRecord]` hinzu. Nur ein fehlendes
Feld ist Legacy; vorhandenes null, unbekannte Recordversionen oder defekte Daten
werden nicht als leere Receipts interpretiert. Jeder Record in Schema 1 enthält
exakten Command/Baseline, ursprüngliche Actor-/Aktivierungs-Auditdaten, angenommenen
Eventpatch oder eigene Antwort, stabile Aktivität und `cloudPending`.
Das sind Annahmebelege und Recoverymarker in derselben vorhandenen Datei, keine
zweite Terminsammlung oder Cloudqueue. Die Arrayordnung ist Annahmereihenfolge.
Receipts bleiben nach ACK als Idempotenzbelege erhalten; dieser PR führt keine
automatische Bereinigung ihrer Historie ein.

Normale ältere Snapshots können neue Receipts, deren Event-/Antwortdaten und
Aktivitäten nicht entfernen. Nur passende ACKs ändern `cloudPending`; ein alter
Snapshot stellt einen quittierten Marker nicht wieder her. completionPayload und
der vorhandene Abschluss-Recoverymarker bleiben unabhängig geschützt. Lesen
migriert, repariert und schreibt nichts. Fehlerhafte Dateien bleiben erhalten.

### Antwortgeschichte bei verzögerten Snapshots

Ein älterer Snapshot kann einen bereits angenommenen Eventbeleg noch nicht kennen.
Wenn deshalb der auf Disk vorhandene Event erhalten wird, bleiben auch dessen im
Snapshot fehlende Teilnahmeantworten erhalten. Das gilt für Legacy-Zu-/Absagen,
gebundene und opaque Antwortpayloads, auch nach ACK und nach Rückverschieben.
Ein Eventbeleg enthält selbst keine fremden Antwortdaten; nur Antwortbelege zu
übernehmen wäre hierfür unzureichend.

Der Persistenceactor entscheidet anhand fehlender Operations-IDs und der exakten
Gruppe/Event-Identität. `MovieNightPlanningResponseHistory` ergänzt rein lesend
berechnete fehlende Response-Identitäten aus dem aktuellen Diskstand, ohne einen
vorhandenen eingehenden Response gleicher Identität zu ersetzen. Die bestehende
gezielte Sicherung neuer angenommener eigener Antwortbelege bleibt zusätzlich
maßgeblich. Es entstehen keine neuen Antworten, Zeitstempel oder Terminbindungen;
historische Entscheidungen bleiben für den neuen Termin effektiv offen.

Das ist kein allgemeiner Union-Merge sämtlicher Gruppen oder Events. Kennt ein
Snapshot alle gespeicherten Belege, gelten seine tatsächlichen Responseänderungen
und -entfernungen weiterhin. Für nicht auf Disk vorhandene Events wird keine
Antwortgeschichte ergänzt; die bestehenden monotonen Quellentombstones behalten
Vorrang. Belegkenntnis ist die Snapshotgrenze, nicht `savedAt`, Geräteuhr oder
Cloud-Pending-Status. Lesen bleibt unverändert schreibfrei.

Der Nachtrag ändert keine gespeicherten Modelle, Formatversionen oder Cloudfelder.
Bereits fehlende Antwortdaten lassen sich aus einem Eventbeleg nicht rekonstruieren;
dieser Schutz verwendet ausschließlich noch tatsächlich vorhandene gespeicherte
Antworten. Die normale Cloudzuständigkeit bleibt unverändert.

Ein tatsächlich gelesener Cloudtombstone setzt zusätzlich den monotonen optionalen
Receiptmarker `sourceRemoved`. Dieselbe Persistence-Tail ordnet dies auch hinter
einem gerade bestätigten, noch nicht veröffentlichten lokalen Write. Der Event
wird nicht aus einem pending Patch rekonstruiert; der Beleg bleibt zur Prüfung
erhalten. Ein solcher Tombstone widerruft auch einen noch vorhandenen ursprünglichen
Createbeleg. Alte Snapshots oder expliziter Retry können das nicht zurücknehmen.

| API-Ergebnis | Nachweis |
|---|---|
| `unchanged` | Geprüfte unveränderte Werte; kein neuer Write |
| `acceptedPendingSync(id)` | Exakter lokaler Write/Read-back mit Recoverymarker; Cloud ausstehend, einschließlich reparierbarer Dirty-Journalfehler |
| `confirmed(id)` | Lokal bestätigt ohne Cloudwriter oder derselbe bereits quittierte dauerhafte Auftrag; kein behaupteter neuer Cloudflush |
| `conflict(message)` | Veraltete Baseline, geänderte/fehlende Quelle, unlesbare Planung oder Abschlusskonkurrenz; kein neuer Auftrag |
| `permissionDenied` / `invalidContext` | Fachrechte bzw. ursprüngliche Zulassung nicht gegeben |
| `storageFailure(message)` | Keine bestätigte lokale Annahme an der gescheiterten IO-Grenze; bei möglicherweise schon geschriebenen Bytes denselben Auftrag erneut lesen |

Taskende oder Void-Flush sind kein Commitbeleg. Erfolgsfeedback verlangt weiterhin
den aktuellen ursprünglichen Kontext. Eine nach Kontextverlust bereits
linearisiert angenommene Operation bleibt auf Disk, ohne alte UI-Rechte zu beleben.

## Bestehende Outbox, Reihenfolge und Cloudkonflikt

Das vorhandene Dirty-Journal bekommt optional `planningRecords` und
`planningCreation` je Event-/Responseeintrag. Alte Einträge bleiben lesbar;
unbekannte Recordversionen, vorhandenes null und IO-Fehler sperren Änderungen.
Antworten und ACKs behalten den Originalstring ihres Kontextfelds exakt.
Event- **und Responsequeues** verwenden intern Gruppe plus stabile Recordidentität.

Zwei eigene Änderungen vor dem ersten ACK bleiben als geordnete Patchkette im
einen bestehenden Eventqueueeintrag erhalten. Nach verlorenem ACK erkennt der
Writer einen exakt passenden bereits angewandten Präfix und schreibt nur den
verbleibenden Suffix. Ein alter Token entfernt weder neuere Queuearbeit noch
deren Snapshotmarker. Eigene Folgeantworten ersetzen im selben Responsequeueeintrag
den älteren Präfix; erst dessen passender neuer ACK bestätigt genau diese IDs.
Die ursprünglichen Terminbindungen werden dabei nicht umgedeutet.

Ein fehlender Serverevent ist ein Konflikt. Ausschließlich ein ausdrücklich beim
ursprünglichen Vorschlagswrite journalisierter Erstanlagebeleg erlaubt die
bedingte Erstanlage samt Patchkette. Aus einer fehlenden Cloudantwort oder einem
alten gewöhnlichen Save wird kein Erstanlagerecht erraten. Die bestehende
Vorschlagsanlage selbst bleibt ihr vorhandener gesonderter API-Pfad.

Vor dem Versand neuer Planungsarbeit prüft der vorhandene Koordinator für jede
ursprüngliche Actorgruppe aktuelle Mitgliedschaft, Auswahl, volle Aktivierung und
frische Schreibzulassung. Nach Neustart sind gespeicherte Aktivierungen nur Audit:
derselbe aktuell ausgewählte ursprüngliche Actor braucht eine neue Zulassung.
Andere Profile werden nicht gewählt. Auch zwischen Eventfetch und bedingtem Save
bleibt die aktuelle Zulassung geprüft. ACKs nach einem Kontextwechsel dürfen
ursprüngliche Marker nicht entfernen. Bereits angenommene Cloudarbeit wird nicht
zurückgerollt; der gleiche Beleg kann später lesend bestätigt werden.

Der Eventwriter wendet nur den beabsichtigten Patch am aktuellen Record an,
vergleicht zusätzlich die alte Fachbaseline und speichert mit
`ifServerRecordUnchanged`. Unbekannte Zusatzfelder und Abschlussdaten bleiben
erhalten. Ein inzwischen anderer Abschluss blockiert Planung. Antworten dürfen
verspätet ankommen: Ihr alter Bezug bleibt alt. Neue Serverplanungsrevisionen
werden nicht nach Geräteuhr verworfen; bekannte ältere lokale Vorgänger-Echos
können bestätigte Revisionen nicht zurücksetzen. Pending lokale Patches bleiben
erhalten, ein tatsächlich gelesener Abschluss wird davon nicht verdeckt.

Fachkonflikte bleiben mit Pendingbeleg und lesbarem Syncfehler bestehen. Es gibt
kein automatisches Rebase/LWW. Automatische Wiederholungen neuer Patch-/Antwortaufträge sind pro
externem Flushauslöser auf drei Versuche begrenzt; Fachkonflikte sperren früher.
Ein ausdrücklicher Retry prüft dieselbe Baseline neu und erfindet keinen Erfolg.
Eine spätere Konfliktoberfläche muss bewusst neue Rechte/Baselines erfassen;
sie darf angenommene fremde Arbeit nicht still ersetzen.

## Konkurrenz zum Abschluss und Datensicherheit

Eine laufende bzw. haltbar angenommene noch unfertige Abschlussabsicht sperrt
Planungs- und Antwortannahme bereits vor dem Eventabschlusswrite. Ein unlesbares
Workflowjournal ist kein Beleg fehlender Absichten. Umgekehrt kann der vorhandene
Abschlussdienst nicht an einer gerade angenommenen Planungs-/Antwortoperation
vorbeilaufen: Er prüft dieselbe Eventreservierung vor Absicht und IO-Grenze.
Abgeschlossene oder unlesbar abgeschlossene Events werden durch keine neue
Planungsoperation mutiert. Löschung berücksichtigt diese Sperren ebenfalls.

Planen und Antworten verändern keine Sichtungsdaten, Filme, Bewertungen,
Entwurfsdateien, Rating-/Movie-Outboxes oder Checkpoints. Unbekannte Daten bleiben
nil. Die fünf Tabs, dauerhaften Stores, zentrale Refreshkaskade und bestehenden
Sheet-/Push-/Mehrfensterbesitzer bleiben bestehen. Neue Komponenten besitzen
weder Live-Domainstores noch Viewpoller oder eine unabhängige Refreshkaskade.

## CloudKit-Schema und Grenzen älterer Clients

| Bestehender Recordtyp | Neues Feld | Typ | Index |
|---|---|---|---|
| MovieNightEvent | planningPayload | optional String, JSON Schema 1 | Kein neuer Index |
| MovieNightResponse | answerContextPayload | optional String, JSON Schema 1 | Kein neuer Index |

Keine neuen Recordtypen. Event-UUID, Base64-URL-Response-ID, vorhandene Gruppenroute
(private/shared bzw. bestehender Nicht-UUID-Legacyweg) und Group-Root-Parent bleiben
unverändert. Bekannte UUID-Gruppen ohne bestätigtes Routing weichen nie in Public aus.
Das vorhandene optionale completionPayload-Feld bleibt Voraussetzung des Abschlusses.

Manuell vor Nutzung in der jeweiligen Umgebung:

1. Im bestehenden Appcontainer **Development** öffnen. Genau die beiden optionalen
   Stringfelder an den vorhandenen Recordtypen ergänzen; keine Pflichtwerte,
   Indizes, Rechte, Recordtypen oder alten Felder ändern.
2. Development speichern. Mit isolierten Testgruppen private/shared und den
   vorhandenen Legacyweg prüfen: Legacyantwort, neuer Bezug, Verschiebung,
   Rückverschiebung, verspäteter alter Client, Offline-Retry und zwei Geräte mit
   konkurrierenden Patches bzw. Abschluss.
3. Die beiden Schemaänderungen gezielt nach **Production** bereitstellen und dort
   die Feldtypen kontrollieren. Keine Bestandslöschung oder Neuerstellung.
4. Den passenden Production-/TestFlight-Build mit bestehenden Gruppen prüfen.

Hier wurde kein Schema bereitgestellt und keine Cloudberechtigung geändert.
Lokale Tests benötigen weder Container noch Account. Alte Clients ignorieren die
neuen Spalten und zeigen weiterhin ihre ungeprüften Entscheidungen. Ein von ihnen
ohne Revision veränderter tatsächlicher Start passt nicht zu neu gebundenen
Antworten. Änderungen **vor dem ersten Bezug**, insbesondere ein vollständiger
Hin-/Rückwechsel durch sehr alte Clients, sind rückwirkend nicht rekonstruierbar.
Es gibt dafür keinen sicheren Zeitstempelersatz und keine Servergarantie. Alte
Binärversionen können beim lokalen Vollsnapshotwrite unbekannte neue Metadaten
verlieren; ein Downgrade ist keine geschützte Migration. Neue Clients bewahren
fehlende, opaque und unbekannte Payloads wie oben beschrieben.

Auch ein vollständig unbeobachteter Hin-/Rückwechsel durch einen alten Client,
der trotz vorhandener Spalte keine neue Revision schreibt, kann aus seinem wieder
identischen Endrecord nicht bewiesen werden. Die strikte Hin-/Rückwechselgarantie
gilt für die hier implementierten revisionierten Writes; während einer abweichenden
alten Startänderung werden gebundene Antworten immer als unpassend erkannt.

## Anschluss und Abnahme

PR 2 verwendet im vorhandenen Detailhost den angezeigten Eventstand und behält die
unveränderte Operations-ID bis zur Bestätigung bzw. geklärtem IO-Retry. Die
endgültigen UI-Zustände und ausdrücklichen Patch-/Konfliktaktionen stehen oben:
**Terminänderungen verlangen neue Teilnahmeantworten; Film und Notiz ändern nur
Informationen.** Konflikte/Sync ausstehend bleiben getrennte Zustände.
PR 3 erweitert ausdrücklich die zentrale Statusprojektion für bewusste Festlegung;
dieser PR implementiert weder diese Regel noch eine Oberfläche dafür. Erweiterte
Payloadschemas benötigen wiederum explizite Versions-/Migrationsregeln.

Isolierte neue Tests unter `filmfreaksTests/MovieNights/Planning` prüfen die Regeln,
echte Dateigrenzen, Read-back-/Journal-/ACK-Fehler, Neustart, schnelle Folgepatches,
Terminkonkurrenz, originale Rechte, Completion-Recovery, Datenparität und identische
Projektionen. Vorherige Unit-/UI-Testdateien bleiben unverändert. Grammatikprüfung
ist keine Typprüfung. Tatsächlich ausgeführte Checks und offene native Prüfungen
stehen im Lieferpaket in VALIDATION.md und in SERIES_ACCEPTANCE.md.

Die bestehende ausdrücklich aktivierte Shell-UI-Fixture injiziert ausschließlich
lokale `MovieNightPlanningAccess`-Dienste, aktiviert dieselben vorhandenen Stores
und bestätigt deren Snapshot vor Antwortaktionen. Ein sitzungsbezogener Seedmarker
verhindert Zurücksetzen angenommener Antworten nach Neustart. Der künstliche
Vorschlagsfall hat nun tatsächlich eine offene Mitgliedsantwort, damit die neue
gemeinsame Einstimmigkeitsregel dieselbe unveränderte UI-Erwartung prüft. Es gibt
keine automatische Livefreigabe aufgrund von `useCloud: false` oder DEBUG.
## TMC-PLANUNG-PR 06/12 – Festlegung eines Abstimmungsergebnisses

Beim [Vergleich](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) wählt das erstellende Mitglied ausdrücklich eine künftige Option. Nur die gesondert bestätigte Übernahme darf den reservierten Filmabend festlegen. Notiz und Zeitpunkt stammen aus dem überprüften Plan. Das Ergebnis öffnet sich über die bestehende Zuordnung zu `resultEventID`. Die Teilnahme aller Mitglieder bleibt offen. Eine offene Übernahme setzt denselben Plan fort.

Die [direkte Terminwahl](MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) ist eine Präferenz. Auch „Alle offenen Termine passen“ und das Speichern ändern ausschließlich die eigene Antwort zur Frage. Weder ein neuer Abend noch eine Zu- oder Absage, eine Kalenderkopie, eine Erinnerung oder eine Aktivität entsteht dadurch. Die Festlegung bleibt eine getrennte Erstelleraktion mit dem vorhandenen Schutz vor Entwurfsverlust. Ihre Ergebnis-ID und der Rückweg bleiben unverändert.

Die [Einladung und Terminvorschau](MOVIE_NIGHT_POLL_CONTRACT.md#einladung-und-vorschau-ab-abstimmungen-pr-03) erzeugen keinen Filmabend. Die veröffentlichte Frage reserviert wie bisher genau eine Ergebnis-ID. Die direkte eigene Antwort bleibt freiwillig. Erst die bestätigte Festlegung verwendet diese Ergebnis-ID und den dann gültigen gespeicherten Titel. Bei vorhandener Notiz folgen zwei Zeilenumbrüche und der vollständige Text. Kalenderkopien, Erinnerungen und Teilnahmeantworten bleiben eigenständig.

Die [Kalenderauswahl vor der Veröffentlichung](MOVIE_NIGHT_POLL_CONTRACT.md#kalenderauswahl-ab-abstimmungen-pr-02) nutzt die vollständigen Monatstage aus `MonthGridBuilder`. Die Einfachauswahl, die Tagesagenda und die native Startzeit eines konkreten Filmabends behalten ihre bisherigen Regeln. Das Auswählen oder Ändern eines Vorschlags erzeugt keinen Filmabend und keine Zusage.

Die [Planungszone einer Terminabstimmung](MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01) bestimmt die Beschriftung bis zur gebundenen Wahl und ihrer Auswertung. Der entstehende Abend erhält den exakten Zeitpunkt der gewählten UTC-Minute. Eine abweichende Geräteanzeige erzeugt keine Verschiebung, keine neue Revision und keinen Antwortbedarf.

Die Ergebnisübernahme erstellt genau das vorreservierte Event mit bestehendem
scheduled-Raw-Value und explizitem PR-03-Festlegungsfakt. Sie erzeugt keine
Teilnahmeantworten, auch nicht für den Ersteller; Passt/Vielleicht bleiben
Pollpräferenzen. Titel/Notiz werden ohne eigenes Eventtitelmodell vollständig
in note übernommen, kein Film wird automatisch gewählt. Der vollständige Plan
fixiert Operation, Termrevision, Urheber und Zeit vor dem ersten Seiteneffekt.
Abwesenheit/geänderte/abgeschlossene Ziele sperren altes Replay. Verbindliche
Zustandsmaschine, Snapshot-5-Migration, Cloud-CAS und konservative Löschgrenze:
MOVIE_NIGHT_POLL_CONTRACT.md. Keine neue Schema-/Rechteänderung in PR 06.

