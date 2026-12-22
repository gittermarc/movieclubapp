# Filmabendabschluss: bestätigte Speichergrenzen und wiederaufnehmbarer Ablauf

## Terminübernahme und Abschluss

Die [bestätigte Terminwahl](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) liefert einen festgelegten Abend ohne Film und ohne abgeleitete Teilnahme. Die Bestätigung schließt ihn nicht ab. Auch nach Wiederaufnahme bleiben Event-ID, getrennte Teilnahme, spätere Filmwahl, Beginn und Abschluss an die bestehenden Zustands- und Berechtigungsprüfungen gebunden. Aus einer Abstimmungsantwort entsteht kein Bewertungsvorgang.

## TMC-PLANUNG-PR 03/12: vollständige Planungsbaseline

Das additive optionale Eventfeld schedulingPayload gehört zur vollständigen
fachlichen Eventbaseline und zur bereits vorhandenen vollständigen Codable-
Eventrevision. Ein parallel vorbereiteter Abschluss erkennt Festlegen/Lösen
deshalb als geänderte Planung. Snapshot-/Journal-/Cloudabschlusswrites erhalten
den lesbaren oder unbekannten Festlegungswert exakt. Ein fieldloser Produzent
entfernt ihn nicht. Planungsaktionen können den unabhängigen endgültigen
completionPayload nicht entfernen oder wieder öffnen. Bestehende Reservierungen,
Absicht, Recovery, Filmtransfer und Rating-Handoffs ändern sich nicht. Gezielte
neue Completion-Revision-/Persistenztests ergänzen diese Grenze. Das zusätzliche
optionale CloudKit-Stringfeld und manuelle Schritte stehen im Planungsvertrag;
hier wurde kein Schema bereitgestellt.

## TMC-PLANUNG-PR 02/12: gemeinsamer Inlinehost

Die beiden bestehenden Detailhosts bieten zusätzlich den flüchtigen Planungseditor.
Er und das Abschlussformular sind gegenseitig ausgeschlossen; Ratingroute und
tatsächliche Sheet-onDismiss-Handoffs bleiben erhalten. Angenommene oder laufende
Abschlussabsichten und unlesbare Journale geben keine Bearbeitung frei. Das
bestehende running-Dictionary veröffentlicht jetzt lediglich seine Änderungen
für die lesende Verfügbarkeit. Checkpoints, Vorbereitung, Intentannahme, Transfer,
Eventcommit, Recovery und Ergebnisse behalten ihre bisherigen Regeln. Planung
schreibt keine Sichtungs-/Film-/Rating-/Entwurfsdaten. Die endgültigen Editor-
zustände und die additive Activityspalte stehen im Planungsvertrag.

## TMC-PLANUNG-PR 01/12: gegenseitige Mutationsgrenze

`MOVIE_NIGHT_PLANNING_CONTRACT.md` ergänzt den Termin-/Antwortbezug. Die bestehende
Abschlussinstanz registriert eine lesende Sperrprüfung im vorhandenen Nightstore:
laufende und haltbar angenommene unfertige Abschlussabsichten blockieren neue
Eventpatches und Antworten. Ein unlesbares Workflowjournal bedeutet keine Freigabe.
Umgekehrt prüfen Abschlussannahme, Preflight und Eventcommit die laufende
Planungsreservierung. Alte ursprüngliche Abschlussbaselines werden nach einer
angenommenen Inhalts-/Terminänderung weiterhin abgewiesen.

Die Snapshotdatei bewahrt zusätzlich versionierte Planungsannahmebelege und deren
ACK-Marker; normale ältere Writes erhalten diese genauso wie completionPayload
und pendingCompletionIDs. Ein Cloudabschluss wird nicht durch einen pending
Planungspatch verdeckt. Keine neue Planungsoperation kann bekannte oder opaque
Abschlussdaten ändern. Bestehende Abschluss-, Movie-, Rating-, Draft- und
Handoffbesitzer sowie der ausdrückliche Transferablauf bleiben zuständig.

## PR 8/8: gemeinsam abgesicherte Ratingnavigation

Die gemeinsame Ratinghandoffgrenze verwendet zusätzlich eine Navigationsrevision
und eine finale Zulassung nach dem letzten Checkpoint. Ein neuer globaler Auftrag
verdrängt eine wartende Bewertungsfortsetzung. Shell-, Content- und Detail-Sheet
bestätigen das tatsächliche Ende ausschließlich aus ihrem `onDismiss`; ein bloßes
Host-onDisappear erfüllt die Grenze nicht. Die bestehende fensterübergreifende
Registry und ihre Checkpointfehler-/Retry-/Cancelregeln bleiben maßgeblich, auch
für Abschlussannahme und Transfermutation. PR 4s damalige Aussage zu unveränderten
Handoffquelldateien ist historisch; dieses eng begrenzte Protokollplus erhält ihre
Semantik und verschärft die Präsentationsbestätigung.

Abschlussdaten, Journal, Transfer, Recovery, Event-ACKs und der PR-5-Ratingeinstieg
bleiben unverändert. Der im bestehenden Host ausdrücklich gestartete Durchlauf
folgt `RATING_CONTINUATION_CONTRACT.md`; der Filmabendabschluss gibt selbst keine
Bewertung ab und beginnt keinen Durchlauf automatisch. Keine neue CloudKit-
Schemaaktion in PR 8. Die unten dokumentierten manuellen Schritte für
MovieNightEvent.completionPayload bleiben Voraussetzung in Development/Production.
Die Serienabnahme einschließlich lokal offener nativer Schritte steht in
`SERIES_ACCEPTANCE.md`.

## PR 5/8: endgültiger Nutzerablauf

Die unten dokumentierten PR-3/4-Speicher-, Zulassungs-, Journal-, Retry- und
Cloudverträge gelten unverändert. PR 5 liefert deren Oberfläche; historische
Aussagen „Oberfläche erst in PR 5“ beschreiben den damaligen Lieferumfang.

1. **Öffnen:** Ein begonnener, nicht abgesagter, nicht abgeschlossener Termin
   bietet in den bestehenden Details Abend abschließen. Die Home-Fokusfrist ist
   hierfür keine Grenze. Die bisherige zentrale Zeitprojektion liefert nur
   lesende Updates. Öffnen, Zeitablauf, Größen-/Schriftwechsel und Rückkehr
   bestätigen weder Durchführung noch Sichtungsdatum.
2. **Auswählen:** Das Formular liegt inline im selben Host. Die aktuelle
   vorgeschlagene Film-UUID und der geplante Termin sind vorbelegt; Ort ist
   optional. Aus aktuellen Gesehen-/Backlogquellen derselben Aktivierung kann
   ein anderer Film gewählt werden, ebenso ausdrücklich Ohne Film abschließen.
   Fehlender Vorschlag verlangt eine Wahl. Eine entfernte Referenz wird erklärt
   und nicht aus ihrem Snapshot oder per Netzwerksuche rekonstruiert. Bei schon
   gesehenem Film erklärt die Oberfläche den vollständigen Erhalt seiner
   Sichtungsdaten; Datum/Ort unten beschreiben ausschließlich diesen Abend.
3. **Verwerfen:** Vor Annahme sind alle Eingaben flüchtig. Unverändertes Abbrechen
   schreibt nichts. Geänderte Eingaben verlangen beim Schließen oder blockierten
   Sheet-Swipe eine Verwerfbestätigung. Während des Commits sind Eingaben,
   Mehrfachbestätigung und Schließen gesperrt. Die native Delegateweitergabe
   erhält das tatsächliche Dismissal des bisherigen Sheetbesitzers.
4. **Bestätigen:** `MovieNightCompletionFormModel` verwendet nur die injizierte
   Prozessinstanz und deren `prepare`/`complete`. Der vollständige Request wird
   vor dem ersten Await erfasst. Neue Ortsangaben werden nur bei Erstbestätigung
   normalisiert; bestehende gespeicherte Absichten werden einschließlich ihrer
   ursprünglichen Ortswerte exakt fortgesetzt. Die Oberfläche schreibt weder
   Movie, Event noch Journal und erzeugt keine eigene Queue oder Bewertung.
5. **Fehler/Fortsetzen:** Lokale Fehler erhalten Eingaben und Meldung. Sobald eine
   Absicht angenommen oder ihre Annahme nach einem fehlgeschlagenen Journalread
   nicht ausgeschlossen ist, bleiben die Eingaben gesperrt. Fortsetzen prüft
   denselben Vorgang; Wiederöffnen übernimmt dessen gespeicherte ID, Film, Datum
   und Ort. Andere Fenster können keinen angenommenen abweichenden Auftrag
   ersetzen. Konflikte/fehlende Quellen bleiben sichtbar. Schließen bewahrt
   angenommene Teilschritte und bezeichnet diese nicht als zurückgenommen.
6. **Erfolg:** Erst `locallyComplete`/`syncPending` beendet das Formular als Erfolg.
   Details zeigen Bestätigungszeit, tatsächlichen Film bzw. ohne Film,
   Sichtungsdatum und optionalen Ort. `syncPending` meldet ausstehenden Versand.
   Antwort-, Absage-, Wiederöffnen- und Löschaktionen entfallen bei Abschlussdaten;
   alte Antwortcallbacks prüfen den aktuellen Event vor jeder Mutation erneut.
   Ein unfertiger angenommener Ablauf wird ausschließlich mit Fortsetzen geprüft.
7. **Bewerten:** Nur der aktuelle tatsächliche Gesehen-Film nach finalem Abschluss
   bietet Film bewerten. Ohne Film, nach Entfernung, bei Backlogrückverschiebung
   oder unklarer Identität gibt es keinen Bewertungsauftrag. Die Route hält
   ursprünglichen vollen Kontext, Profil-/Mitgliederrechte, Eventrevision und
   Quellenlease. Kalender und Aktivität schließen erst ihre vorhandene Auswahl;
   erst deren tatsächliches `onDismiss` reicht die Route weiter. Danach laufen
   unveränderter Shellcheckpoint und tatsächliches Root-Sheet-Ende, erneute
   Prüfung und genau der vorhandene `MovieRatingFlowHost` mit aktueller UUID.
   Kein zweiter Editor, Detail-Metadatenabruf, Tabwechsel oder automatischer Save.
   Ohne Profil ist die bisherige Mitgliedsauswahl im Ratinghost zuständig.
8. **Home:** Bestehende Storebeobachter erneuern dieselbe Fokus-/Beitragsprojektion.
   Der abgeschlossene Event entfällt; nächste Termine bleiben sichtbar. Fehlende
   Bewertungen folgen ausschließlich dem bestehenden OwnMovieRatingResolver;
   reine Textbeiträge bleiben Beiträge. Neue Präsentationsmodule starten keine
   automatischen Cloud-/TMDb-Refreshs. Die ausdrücklichen PR-4-Zulassungsreads und
   die vorhandene Poster-Pipeline bleiben an ihren bisherigen Grenzen.

Formularidentität und Profil-/Mitgliederwechsel werden synchron entwertet, auch
bei A → B → A, gleichen Namen und weiterhin sichtbarer View. Die erste volle
Aktivierung bleibt verbindlich. Film-/Listenrundläufe entwerten die bisherige
Auswahl ebenfalls; vor Annahme kann der Nutzer sie ausdrücklich neu wählen.
Nach Suspension darf nur der unverändert gültige Request Feedback veröffentlichen.
Angenommene Arbeit bleibt im Originalkontext; keine automatische Gruppen-/Profilwahl.

DisplaySettings, vorbereitete Poster und bestehende Planungsflächen bleiben
gemeinsam. Formulartexte, Fehler und Aktionen wachsen natürlich. Native kompakte
Datumswahl hat bei geringer Breite/großer Schrift eine umbrechende Alternative;
Monats-/Jahreswechsel erhalten Uhrzeit und einen gültigen Kalendertag. Hauptaktionen
sind mindestens 44 Punkte hoch. Überschriften und Beschriftungen geben eine
natürliche VoiceOver-Reihenfolge vor; deckende Flächen und Konturen berücksichtigen
Reduce Transparency/hohen Kontrast, neue Bewegungsanimationen werden nicht ergänzt.

Neue isolierte Tests prüfen Eingaben ohne Writes, aktuelle/abweichende/fehlende
Filme, Gesehen mit nil-Datum, ohne Film, Quellenrundläufe, Retry nach Teilschritten,
Kontextwechsel vor/während Commit, zwei native Hostingfenster, bestehende
Homebeitragslogik und natürliche Layoutgrößen. UI-Tests prüfen tatsächliche
Home-/Kalenderhosts, Abbruch/Swipe, Retry, Profil-/Gruppenwechsel, großen Text und
direkten Ratingeinstieg. Bestehende Kalender-/Roulette-/Checkpointtests bleiben
bytegleich. Native Ausführung und VoiceOver-Abnahme sind ohne Apple-Toolchain
lokal offen; ausgeführte Prüfungen werden ausschließlich im Lieferpaket bestätigt.

PR 5 ergänzt keine CloudKit-Felder. Vor Nutzung der Oberfläche müssen die unten
unverändert dokumentierten Schritte für `MovieNightEvent.completionPayload` in
Development und Production erfüllt sein. Es erfolgt keine automatische Schemaaktion.
PR 6–8 bleiben eigene Folgeaufträge auf dem jeweils erneut gelieferten Projekt.

## PR 4/8: vollständiger Ablaufdienst, Oberfläche erst in PR 5

Dieser Abschnitt ergänzt die unten unverändert dokumentierte PR-3-Datengrundlage und ersetzt deren damalige Anschlussplanung für PR 4. Die öffentliche Oberfläche bleibt PR 5. Der aktuelle Dienst ist die eine prozessweit besessene Instanz `FilmfreaksLiveAppEnvironment.movieNightCompletion`; sämtliche Domainstores, Inbox-/Handoff-, Rating-, Entwurfs-, Refresh- und Queuebesitzer bleiben dieselben.

### Auftrag und Zulassung

`prepare(eventID:operationID:movieID:watchedDate:location:)` erzeugt einen flüchtigen `MovieNightCompletionWorkflowRequest`. Er hält eine originale PR-3-Session mit vollständigem `MovieRatingWriteContext` samt `activationID`, ursprünglicher Profil-/Useraktivierung und Mitgliederidentität, Event-/Anfrage-/Storeaktivierungsrevision, aktuellem Discoveryticket und Quellenlease. `movieID == nil` ist eine ausdrückliche Auswahl ohne Film. Datum und Ort stammen aus diesem Auftrag; eine Darstellungszeitzone verändert keinen gespeicherten Zeitpunkt.

Vor Annahme müssen aktuelles originales Mitglied, exakte nichtoptionale Eventgruppe, voller Kontext und Schreibzulassung passen. Ein abgesagter oder zukünftiger noch nicht abgeschlossener Event ist gesperrt. Ein vorhandener anderer oder unlesbarer Abschluss wird nicht ersetzt. Vor der ersten Movie-Mutation liest `confirmCompletionBase` den tatsächlichen Diskbestand nach der vorhandenen Persistence-Tail und prüft dieselbe Eventrevision.

Live verwendet die Schreibzulassung die aktuelle zentrale Discoveryautorität und eine rein lesende Account-/Rootprüfung. Für geteilte Gruppen muss außerdem die aktuelle akzeptierte Share-Teilnahme `readWrite` besitzen. Unbekannte oder nur lesende Teilnahme erlaubt keine lokale Übernahme. Der bestehende echte Public-Legacyweg behält seine Account-/Routingsemantik; es wird kein probeweiser Cloudwrite durchgeführt. Tests injizieren lokale Zulassungen. Ein temporärer Ausfall verlängert keine alte Aktivierungsberechtigung und ändert keine Auswahl.

Der tatsächliche Film wird ausschließlich per UUID aus den aktuellen Arrays desselben MovieStore-Kontexts aufgelöst. Fremde Gruppenfelder, fehlende oder mehrfach vorhandene UUIDs sind Fehler. Historische nil-Gruppenfelder bleiben nur innerhalb der tatsächlich aktuell geladenen Gruppenliste kompatibel; sie verleihen keiner fremden Liste Rechte. `MovieNightMovieRef` ist ausschließlich Anzeige-/Zuordnungsinformation. Titel, Jahr, Poster oder TMDb-ID können keinen entfernten Film rekonstruieren.

Bei unterschiedlicher UUID und einem Treffer der vorhandenen Dublettenregel wird die Aktion mit einem verständlichen Identitätskonflikt angehalten. Auch ein Titel-/Jahrtreffer mit widersprechenden TMDb-IDs wird nicht verschmolzen. PR 5 muss dann eine ausdrücklich gewählte aktuelle Identität beziehungsweise ohne Film anbieten. Bereits gesehene Filme werden unter ihrer eigenen UUID unverändert verknüpft, einschließlich unbekanntem Datum, bestehendem Ort und Text-/Zahlenbeiträgen.

### Dauerhafte Zustände und lokale Erfolgsgrenze

Das lokale `movie-night-completion-workflows.json` hat Schema 1. Ein Eintrag pro exaktem Gruppen-/Eventschlüssel speichert denselben unveränderlichen Abschluss, ursprüngliches vollständiges Event, ursprüngliche Aktivierungs-/Profil-IDs als Auditdaten, Metadatenfingerprints und einen stabilen Movie-Savetoken. Es enthält keinen kopierten Moviebestand und kann keinen fehlenden Film wiederherstellen. Es ist keine Cloudqueue. Read, Compare, atomarer Write und exakter Byte-Read-back laufen je Journaländerung in einem synchronen MainActor-Turn. Beschädigte oder unbekannte Dateien bleiben gesperrt erhalten.

| Gesicherter Stand | Nächster zulässiger Schritt / Wiederanlauf |
|---|---|
| Noch kein Eintrag | Checkpoints, aktuelle Quelle, Event und Schreibzulassung prüfen; Absicht vor jeder Domainmutation bestätigt anlegen. Ein fehlgeschlagener Erstwrite ist keine Annahme. |
| `accepted` | Aktuelle Quelle und Fingerprints prüfen. Backlog unter derselben UUID übernehmen oder unveränderten Gesehen-Film verknüpfen. Ein erkennbarer bereits ausgeführter identischer Transfer wird nur bestätigt. |
| Movie-Save angenommen, `accepted` noch gespeichert | Bestehender Movie-Save und Caches rekonstruieren den Listenstand. Ziel erneut prüfen; weder neue Filmkopie noch zweiter Save-/Deleteauftrag. |
| `movieCommitted` | Keine erneute Filmänderung. Aktuelle Identität/Anwesenheit und Event prüfen, dann vorhandenen PR-3-Commit verwenden. |
| Event angenommen, `movieCommitted` noch gespeichert | Derselbe Eventabschluss wird durch strikten Read bestätigt. Danach den finalen Ablaufstand sichern. |
| `finished` | Nur Ergebnis/Event/Marker lesen; gegebenenfalls eine schon angenommene Outboxabsicht reparieren. Kein weiterer Film-/Abschluss-/Aktivitätsauftrag. Automatische Wiederaufnahme überspringt fertige Einträge. |
| `pauseReason` vorhanden | Konflikt bleibt sichtbar erhalten, automatische Folgeversuche unterbleiben. Nur eine neue ausdrückliche, aktuell geprüfte Anfrage darf erneut prüfen. Keine Rücknahme einer Teilmutation. |

Die Movieprimitive arbeitet ohne Suspension: aktuelle Baseline beider Listen bestätigen, genau einen Save im bestehenden Moviejournal mit dem stabilen Transfertoken und `isBacklog == false` schreiben/zurücklesen, beide Arrays unter unterdrückten unabhängigen didSet-Diffs ändern, beide Zielcaches unmittelbar schreiben/zurücklesen. Erst danach übernimmt der vorhandene Moviekoordinator denselben Token. Ohne Cloudwriter wird ausschließlich dieser passende Recoverytoken nach bestätigten Caches entfernt. Scheitert eine Grenze, bleibt angenommene Teilmutation erhalten und wiederaufnehmbar.

Beim Backlogtransfer bleiben `Movie.id`, Ratings, Metadaten, Vorschlagende, `addedAt`, Hinzufügende und Gruppenherkunft erhalten. Geändert wird das ausdrücklich bestätigte Datum und, falls angegeben, der ausdrückliche Ort. nil-Ort bedeutet keine neue Ortsangabe und löscht keinen bestehenden Filmort. Es gibt keinen Cloud-Delete derselben Film-ID und keinen Rating-Delete. Bei schon gesehenem Film werden auch nil-Datum und sämtliche vorhandenen Angaben unverändert gesichert. Ohne Film gibt es überhaupt keinen Movie-/Rating-/Entwurfswrite.

Erst nach dem bestätigten Movie-Schritt, dem PR-3-Eventcommit und dem bestätigten finalen Ablaufwrite heißt der Gesamtvorgang lokal fertig. Ausstehender Cloudversand verwendet ausschließlich die beiden vorhandenen Queues. Ein PR-3-Outboxjournalfehler ist durch dessen gemeinsam gespeicherten Snapshotmarker gesichert und ergibt weiterhin lokal fertig / Sync ausstehend; die verlorene Transportabsicht wird aus diesem Marker ergänzt. Keiner dieser Werte behauptet eine atomare Cloudtransaktion oder einen Cloud-ACK.

### Wiederholbarkeit, Konflikte und neuere Daten

Doppeltaps und Fenster mit derselben ursprünglichen Auswahl teilen laufende Arbeit; abweichende Auswahl ersetzt keinen angenommenen Auftrag. Bei Wiederanlauf oder erneuter gleicher Anfrage wird die bereits gespeicherte Vorgangs-ID übernommen. Erfolgreiche Wiederholung erzeugt weder Movie, Abschluss, Bewertungsentwurf noch Aktivität erneut. Es wird kein neuer Aktivitätsrecordtyp eingeführt; die bestehenden abgeleiteten Aktivitäten behalten ihre IDs und Herkunftszeitpunkte.

Nach jeder Suspension werden ursprüngliche Rechte und Revisionen erneut geprüft. Die Quellenlease entwertet das Event-IO-Permit schon synchron in `Published.willSet`, wenn der Film entfernt, umgeordnet oder seine Metadaten geändert werden. Löschen/Wiedereinsetzen und A → B → A reaktivieren es nicht. Ratings werden für den Metadatenfingerprint ausgenommen; ihre eigenen Generationen und ACK-Grenzen bleiben zuständig. Nur die eng begrenzte eigene synchrone Transfermutation aktualisiert die Lease. Taskabbruch entwertet das Permit ebenfalls.

Spätere lokale Edits und Deletes ersetzen einen noch vorhandenen unterbrochenen Recovery-Save im bestehenden Moviejournal auch ohne Cloudwriter. Beim Replay eines teilweise geschriebenen Cachepaars haben die Ratings des journalisierten Zielcaches Vorrang vor einer alten Quellkopie; der Movie-Payload ersetzt keinen neueren Rating-ACK. Unmittelbare Cachewrites entwerten ältere verzögerte Snapshots auf der vorhandenen seriellen Dateigrenze. Die Presence-Revision schützt einen Transfer vor schon laufenden älteren Reads auch nach seinem ACK. Alte Movie-ACKs entfernen nur ihren Token; alte Rating-ACKs behalten ihre bisherigen Mutations-/Revisionsgates.

Fehlt die Quelle inzwischen, wurde sie widersprüchlich geändert oder der Event anders abgeschlossen, pausiert der ursprüngliche Auftrag. Er stellt keinen Film wieder her und rollt eine bereits angenommene Übernahme nicht zurück. Ein Schritt nach `movieCommitted` schreibt keine alten Filmdaten erneut; neuere aktuell vorhandene Angaben bleiben unangetastet. Ein bereits fertiger Event bleibt auch nach einer späteren ausdrücklichen Filmlöschung ein gültiger historischer Abschluss.

### Lebenszyklus, offene Editoren und Ergebnisse

Die vorhandene appweite `appRefresh.didComplete`-Grenze stößt nach passenden erfolgreichen initialen Movie-/Mitglieder-/Eventloads `resumePending(context:)` an. Der Dienst startet dabei keine Discovery-/Refreshkaskade und keine Viewtasks oder Pollingschleife. Persistierte Auditaktivierungen erteilen nach Neustart keine Rechte: Die aktuelle Gruppe und das aktuelle ursprüngliche Mitglied müssen passen, dazu aktuelle Daten und eine neue Session. Es gibt keinen automatischen Gruppen-/Profilwechsel. Gruppenwechsel unterdrückt alte Veröffentlichungen; bereits angenommene Arbeit bleibt unter ihrer Originalgruppe gespeichert.

Die bestehenden fensterübergreifenden Checkpoint-/Close-/didDismiss-Verträge bleiben vorgeschaltet. Journalannahme und die eigentliche synchrone Movie-Mutation laufen jeweils im letzten Callback derselben Registry, ohne Await-Lücke zwischen letzter Hostprüfung und Mutation. Inzwischen geöffnete Editoren treten vor diesem Callback bei. Ein fehlgeschlagener Checkpoint bleibt im ursprünglichen Editor pausiert, bis dessen bestehendes Retry/Abbrechen ausgeführt wird. Bloßes Verschwinden umgeht ihn nicht. Es wird keine Bewertung automatisch abgegeben. Die beiden bisherigen Handoffklassen bleiben unverändert.

`MovieNightCompletionOutcome` unterscheidet `locallyComplete`, `syncPending`, `recoverableFailure` mit genauer Grenze, `invalidAction` und `conflict`. Die Grenzen sind Checkpoint, Absicht, Movie, Movie-Fortschritt, Event und finaler Ablaufwrite. Rückmeldungen werden nur für den noch gültigen ursprünglichen Kontext veröffentlicht. Pausierte Konflikte und Journalfehler sind über die lesbaren Dienstzustände verfügbar. Die PR-5-Oberfläche muss die vorhandene Prozessinstanz, diese Request-/Ergebnisidentitäten und die vorhandenen Sheet-Hosts verwenden; sie darf keine eigene Queue, Sammlung oder automatische Bewertung ergänzen.

### Prüfung und CloudKit

Neue kontrollierte Tests verwenden jeweils eigene `DataSafetyResources`, echte isolierte Dateien, fehlerliefernde Read-/Write-/Read-back-/Removalgrenzen, lokale Autorisierung und Fake-Transporte. Sie decken Transfers, Gesehen/nil-Datum, ohne Film, fehlende Referenzen, Dubletten, alle dauerhaften Grenzen, Neustart nach jedem Teilschritt, parallele Fenster, originale Kontext-/Profil-/Mitglieds-/Quellenrechte, konkurrierende Abschlüsse, reale Entwurfs-Handoffs sowie alte Cachewrites, Movie-/Rating-ACKs und Cloudantworten ab. Bestehende Assertions/Testdateien bleiben unverändert.

PR 4 ergänzt kein CloudKit-Feld und führt keine Schemaaktion aus. Die unten dokumentierten manuellen PR-3-Schritte für Development und Production bleiben unverändert Voraussetzung. Hier fehlen Swift/Xcode/Simulator. Tatsächlich ausgeführte Grammatik-, Integritäts-, Paket- und Installerprüfungen stehen im Lieferpaket; Debug-/Release-Build, gezielte und gesamte native Swift-/UI-Suite sowie Geräte-/VoiceOver-/Performanceprüfungen bleiben lokal offen. Die öffentliche UI-Abnahme folgt in PR 5.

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
