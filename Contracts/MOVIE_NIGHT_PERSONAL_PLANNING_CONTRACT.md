# Persönliche Filmabendplanung

## Abschluss PR 5/5: produktive Bedienung, 28.10.2026

Dies ist der maßgebliche Abschlussstand. Die darunterstehenden PR-1–4-Abschnitte
bleiben historische Anschlussbeschreibungen; ihre damaligen offenen Folge-PRs
sind durch diesen Abschnitt ersetzt. Roadmappunkt 9 ist im vereinbarten Umfang
im produktiven Quellstand integriert. Native Abnahme ist weiterhin ausdrücklich
offen, solange die unten genannten Apple-SDK- und Geräteprüfungen nicht laufen.

### Ausdrückliche persönliche Auswahl

Die [Zeitdarstellung einer Abstimmung](MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01) verändert keine persönlichen Daten. Kalenderkopie und Erinnerung verwenden weiterhin den tatsächlichen Start des bestehenden Filmabends. Weder eine Auswahl in der Abstimmung noch eine geänderte Gerätezone erzeugt dafür einen persönlichen Auftrag.

Beide Detailhosts bieten „Erinnerung auf diesem Gerät“ für das aktuell
ausgewählte tatsächliche Gruppenmitglied. Vorschlagenden- und Gruppenwrite-
Privilegien sind keine Voraussetzung. Gruppe, vollständige Profil-UUID und
aktuelle Originalquelle bestimmen den Schlüssel. Namen sind Darstellung.
Die vier Wahlen sind Aus, 30 Minuten, 2 Stunden und 24 Stunden vorher.
Kalenderübernahme, Teilnahme, Festlegen und Abstimmen erzeugen kein Opt-in.

MovieNightReminderEditorModel verwendet ausschließlich die bestehende
MovieNightReminderPreferenceStore.set-Grenze mit aktueller ReminderReadLease,
bestätigtem atomarem Write/Read-back und stabiler Operations-ID. Lokale Fehler
erhalten die Auswahl und denselben Auftrag für den Retry. Nach unklarem
Read-back wird keine Systemannahme erfunden. Ein bereits dauerhaft angenommener
Wunsch bleibt an seiner Originalgruppe und Profil-UUID; spätere Rückmeldungen
werden nicht als Erfolg eines inzwischen anderen Profils angezeigt.

Der vorhandene Prozessbesitzer führt danach den bestehenden begrenzten
Systemabgleich aus. Neue Views besitzen weder eine zweite Präferenzablage noch
Scheduling-, Polling-, Refresh- oder Tapnavigationlogik. Die injizierbaren
MovieNightReminderServices referenzieren die bestehenden gemeinsamen Besitzer.

### Verständliche Belege und Berechtigung

Die Oberfläche unterscheidet dauerhaft gespeicherten Wunsch, laufende Prüfung,
tatsächliche Addannahme, tatsächlich bestätigten passenden offenen Systemauftrag,
Pause/ungeklärte Quelle, verstrichenen Vorlauf, Kapazitätszurückstellung,
fehlende/nicht lesbare Berechtigung und Fehler. Die vollständige aktuelle
Choice-/Generation-/Terminbindung wird geprüft; eine logische Request-ID allein
belegt keine aktuelle Erinnerung. Aus/beendet bedeutet nicht automatisch, dass
eine noch ungeklärte Systementfernung bereits bestätigt ist. Gemeinsame
Abgleichfehler bleiben zusätzlich sichtbar und können ausdrücklich erneut
geprüft werden. Ein lokaler Wunsch heißt niemals „Erinnerung gesetzt“.

NotificationsPermissionManager bleibt der einzige Berechtigungsbesitzer mit
denselben tatsächlichen Settingsreads und zusammengeführten Requests. Die
Startpolitik aus PR 3 wird bewusst ersetzt: Bootstrap installiert Delegate,
registriert APNs und liest Einstellungen ohne Systemdialog. Nur die ausdrückliche
Aktion „Mitteilungen erlauben“ fragt bei aktuell notDetermined an. Denied zeigt
eine Erklärung und Systemeinstellungen statt erneuten Promptloop. Provisional
und ephemeral werden als möglicherweise leise und ohne Laut-/Zustellgarantie
erklärt. Beim Zurückkehren liest das Formular die tatsächlichen Einstellungen
erneut; ein Readfehler ist weder Ablehnung noch Erlaubnis.

### Übersicht, Lebenszyklus und Kalendergrenze

Die vorhandene Planung erhält einen erreichbaren Überblick, keinen neuen
Haupttab. MovieNightReminderOverviewScope bindet Gruppe und Profil-UUID;
MovieNightPresentationIdentity entwertet A→B→A. MovieNightReminderProjectionModel
liest die bestehenden persönlichen Wünsche und Systemprojektionen einmal je
Oberflächenereignis. Zeilen erhalten ausschließlich Werte. Keine OS-Abfrage in
body/onAppear je Zeile und keine zusätzliche Refreshkaskade entstehen.
Published-Callbacks verwenden ihre emittierten Werte, damit auch der letzte
bestätigte Systemstand ohne weiteren Trigger sichtbar wird.

Geplante, pausierte und kapazitätsbedingt zurückgestellte Wünsche bleiben
prüfbar. Bei aktueller Originalquelle führt dieselbe Formulargrenze zum
ausdrücklichen Ausschalten; dafür ist keine Zukunftsplanbarkeit erforderlich.
Fehlende Originalquellen werden erklärt und verleihen keine erfundenen Rechte.
Beendete Quellen benötigen ohnehin ein neues ausdrückliches Aktivieren.

Der Wunsch folgt einer Terminverschiebung, sobald der Abend wieder geplant
oder festgelegt ist. Offene eigene Teilnahme bleibt offen. Aktuelle eigene
Absage pausiert. Bestätigte Eventabsage, Completion, Entfernung, Mitglieds-
oder Gruppenzugriffsverlust beenden die passende Wahl dauerhaft. Wiederöffnen
und Wiedereinsetzen aktivieren sie nicht automatisch. Normale Gruppen-/
Profilwechsel übertragen und löschen keine fremden persönlichen Wünsche.

Die Kalenderkopie aus PR 1 behält ihren eigenständigen Editor und lokalen
Übernahmebeleg. Reminderänderung oder Ausschalten löscht keinen externen
Kalendereintrag. Spätere Änderungen am Filmabend aktualisieren eine bestehende
Kalenderkopie nicht automatisch. Beide Status werden unabhängig angezeigt.

Bereits beim System hinterlegte Hinweise können ohne geöffnete App erscheinen.
Änderungen anderer Geräte können erst berücksichtigt werden, wenn diese App
den aktuellen Stand erhalten hat. Es gibt weder Always-on-Verarbeitung noch
eine Zustellgarantie oder eine neue Background-Capability.

### Präsentationsbesitz und Qualität

Kalender, Reminder und Übersicht verwenden vor neuen Präsentationen die
bestehende appContextTransition-/Mehrfenster-/Ratinggrenze. Ohne Shell bleibt
der bisherige injizierbare lokale Handoffpfad erhalten. Nach tatsächlichen
Checkpoints und Sheetenden werden ursprüngliche Quelle und Identität erneut
geprüft. Neue Editoren anderer Fenster werden durch die bestehende Registry
mit erfasst. Unmontierte Reservierungen dürfen ausschließlich ohne erfundenes
Sheetende freigegeben werden. Ein eigener Montagecallback publiziert keinen
Viewzustand. Montierte Ressourcen bleiben bis zum wirklichen onDismiss
gebunden; äußere Detailhosts geben Navigation erst nach ihrem echten Ende frei.

Ungespeicherte Auswahl verlangt „verwerfen und schließen“ oder „weiter
bearbeiten“. Lokale Fehler behalten Eingaben. Profil-/Quellenwechsel entwertet
unangenommene Aufträge monoton. Kalendereditor, Reminderformular und bestehende
Edit-/Completion-/FilmPollformulare präsentieren nicht konkurrierend.

DisplaySettings, adaptive vertikale Texte, lesbare Breiten, semantische
Symbole/Labels, mindestens 44-Punkt-Aktionen und systemeigene Forms berücksichtigen
lange Namen, kleine Geräte, Split View und große Schrift. Status ist niemals
nur Farbe. Native Hell/Dunkel-, Kontrast-, Reduce-Motion- und VoiceOverabnahme
bleibt erforderlich.

Neue isolierte Modell-/UI-Tests ergänzen alle vorhandenen Serienregressionen.
Uhr, Locale, Quellen, Permissionclient, Speicher und Kalenderadapter bleiben
injizierbar; echte Dialoge, produktive Ressourcen und globale Sprach-/
Systemeinstellungsänderungen sind ausgeschlossen. Der durchgehende manuelle
Weg und Committext stehen in PR_NOTES/TMC_KALENDER_PR5.md. Native Debug-/Release-
Builds, Warnungen, Swift-/UI-Tests und Geräteabnahme wurden hier mangels
Swift/Xcode nicht ausgeführt. Tatsächlich ausgeführte Paket-/Quellprüfungen
stehen separat in VALIDATION.md der Lieferung. Bestehende Tests und
Projekt-/Scheme-/Signing-/Deployment-/Sprach-/Concurrencyeinstellungen bleiben
erhalten; keine CloudKit-Schemaänderung oder automatische Kalendersynchronisation.

## Umfang PR 4/5: geprüfter persönlicher Öffnungsauftrag

Historischer Anschlussstand PR 4; die sichtbare Einstellung ist im vorstehenden
Abschluss PR 5 integriert.

### Ursprung und tatsächliche Aktion

Die bestehende `AppPushInbox` bleibt die einzige Inbox. Ihr Request enthält
optional `MovieNightReminderOpeningContext`: tatsächliche Systemrequest-ID und
strikt decodiertes Payloadschema 1. Die gesamte persönliche Namespacefamilie,
persönliche Payloadschlüssel und reservierte Reminderkinds werden vor dem
generischen groupId-Zweig erkannt. Fremde/fehlende IDs, beschädigte,
widersprüchliche und zukünftige Ursprünge erhalten keinen Activityfallback.
`reviewerID` bleibt ausschließlich Ratingbezug.

App- und Scenedelegate geben dieselbe tatsächliche Request- und Aktionskennung
an den Router. Nur `UNNotificationDefaultActionIdentifier` erzeugt einen
Öffnungsauftrag; Wegwischen und unbekannte Aktionen tun das nicht. Die Inbox
dedupliziert Request-ID und vollständige kanonische Payload einschließlich
Choice, Schedulegeneration und Termin auch nach Abschluss. Warm-/Coldcallbacks
navigieren einmal; eine neue Generation ist eine andere Zustellidentität.
Persönliche NotificationCenter-Signale enthalten keinen generischen Gruppenbefehl.

### Dauerhafte Annahme und aktuelle Quelle

`MovieNightReminderReceiptStore` hält je logischer Request-ID den letzten
tatsächlich zurückgekehrten Addbeleg in der eigenen versionierten Datei
`personalPlanning/reminderDeliveryReceipts-v1.json`. Der vorhandene serielle
Reconciler meldet die wirkliche Addannahme synchron; atomarer Write und identischer
Read-back bestätigen erst den persönlichen Beleg. Ein Belegwritefehler behauptet
keinen OS-Rollback. Ein Pendingread erfindet keinen zurückgekehrten Addcallback.
Alte Installationen ohne solchen Beleg erhalten keine nachträglich erfundene
Öffnungsvollmacht. Unlesbare/fremde Versionen bleiben unverändert und sperren.

Der lesende Verifier verlangt Originalgruppe/Event, Empfänger-UUID, aktuelle
aktive Choice-ID, exakte Generation, vollständigen Termin und passenden
dauerhaften Addbeleg. Namen, Titel und Kalenderbelege erteilen keine Rechte.
Aus, terminale Choices und überholte Generationen sind endgültig überholt.
Nach erfolgreichem bestehendem Gruppenrefresh wird ausschließlich das aktuelle
Event aus dem bestehenden Nightstore geöffnet. Aus der Payload entsteht keine
Eventkopie und keine Präferenz, Teilnahme, Sichtung oder Abschluss.

Unveränderter Zeitfortschritt ready → leadElapsed → startPassed erhöht die
Schedulegeneration nicht mehr. Er erzeugt weiterhin keine vergangenen oder
nachgeholten Systemrequests. Ein begonnener unverändert wirksam geplanter Abend
darf lesend geöffnet werden. Absage, Teilnahmeabsage, erneuter Vorschlag,
Nachrichten-/Quellen-/Terminwechsel und Rückwechsel entwerten die alte Generation.
Archivierte blockierte Zustände werden durch Zeitablauf nicht wieder planbar.
notLoaded/partial/temporary unterdrücken Requests, behalten jedoch bestätigte
Schedulingidentität: ein noch laufender Read ist kein neuer Gegenbeweis.

### Bereitschaft, Profil und Lebensdauer

Strukturell gültige Coldtaps werden sofort gepuffert. Vor Abschluss des lokalen
Snapshotreads bleibt der Auftrag in der Inbox; ein tatsächlicher Lesefehler
erhält einen erklärbaren Fehlerzustand. Splash, Quickstart, exklusiver
Fensterclaim, fensterübergreifender Ratingcheckpoint und tatsächliches äußeres
Sheetende bleiben unverändert. Vor Aktivierung und Zielnavigation werden auch
inzwischen neu geöffnete Editoren anderer Fenster erneut geprüft. Fehlgeschlagene
Checkpoints behalten ihren ausdrücklichen Retry; persönliche Prüfungen umgehen
ihn nicht.

Vor irgendeiner Aktivierung muss `SelectedUserSelectionStore` für genau die
Zielgruppe bereits die exakte Empfänger-UUID enthalten. Bei aktiver Zielgruppe
muss auch die tatsächliche Auswahl passen. Der geprüfte vorhandene Gruppenwechsel
darf diese gespeicherte Auswahl normal laden; selectedUser wird niemals aus der
Payload gesetzt. Nach dem Memberrefresh werden tatsächliche ausgewählte UUID,
Originalgruppe und autoritativ bestätigte Mitgliedschaft erneut geprüft.
Namensfallback, globale Best-effort-Identität und users.first sind kein Nachweis.

`MovieNightReminderOpeningSession` bindet den Versuch bereits beim Claim an
Profil-/Gruppen-/Quellenaktivierungen. Die bestehende Inbox hält ihre flüchtigen
Leases auch über Fensterwechsel und Checkpointfehler. Nur die synchrone geprüfte
eigene Aktivierung darf den Kontext übernehmen. UUID-/Gruppen-/Termin-/Nachrichten-
und Quellenrundläufe reaktivieren keinen alten Versuch. Gespeicherte Profilauswahl
hat eine prozessinterne Identitätsrevision; reine Namensupdates ändern sie nicht.
Nach jedem Await und jeder geschützten Übergabe wird erneut geprüft.

Bei falschem Profil endet nur dieser Auftrag. Eine kleine Wiederaufnahmefläche
führt zur vorhandenen manuellen Gruppen-/Profilwahl. Nur ausdrücklich
`Erneut öffnen` erzeugt einen neuen Request und eine neue Lease; erneute
Delegatecallbacks tun das nicht. Persönliche Identitätsfehler setzen weder
deliveryPaused noch waitingForRefresh und halten Folgeaufträge nicht auf.
Vorübergehende Gruppen-/Refreshfehler behalten ihre bisherige Recovery; der
gesonderte refreshFailed-Prüfschritt verlangt keinen erfundenen erfolgreichen Read.

Nach dauerhaft bestätigter Accountpause darf ein gültiger Tap die vorhandene
echte Gruppenprüfung und den Refresh erreichen. Erst deren neue passende Quellen
geben die Navigation frei. Ein fehlgeschlagener Pausenwrite gibt keine Rechte.

### Vordergrund und Prüfung

Der Delegate benutzt nur eine injizierbare Prüfclosure, installiert von der
vorhandenen Liveumgebung. Er konstruiert keine produktiven Abhängigkeiten.
Eigene Hinweise sind bis zur Installation geschlossen. Persönliche Belege,
Ledger, bekannte Quellenwidersprüche und tatsächlich dargestellter Titel/Text
werden geprüft. Text muss die gespeicherten Gruppen-/Profilnamen und
ursprünglichen IDs entsprechend dem bestehenden Codec nennen. Eine andere
sichtbare Gruppe oder ein anderes sichtbares Profil allein löschen keinen
ausdrücklichen Wunsch. Activity-/CloudKit-Vordergrundoptionen bleiben erhalten.

Neue isolierte Ingress-, Koordinator-, Lease-, Quellen-, Generationen-, Startup-
und Belegtests verwenden lokale Ressourcen und Fakes. Bestehende Push-/Refresh-/
Ratinghandoff-/Startup-/Quickstartregressionen bleiben erhalten. Ein Lifecycle-
Assertionzweig präzisiert die neue Trennung zwischen unbekanntem Read und
tatsächlich geänderter Schedulingidentität. Native Ergebnisse werden nur nach
tatsächlicher Ausführung genannt; Paket-/Grammatikchecks stehen im Lieferpaket.

## Umfang PR 3/5: tatsächlicher Adapter und produktiver Prozessabgleich

Historischer Anschlussstand PR 3; nachfolgende PR-1/2-Abschnitte erklären
die erhaltenen Grundlagen. Tapnavigation und Bedienung sind inzwischen integriert.

### Systemwirkung, Reihenfolge und Belege

Genau ein `MovieNightReminderProcessOwner` gehört der Liveumgebung. Er verwendet
deren bestehende Stores und den geteilten persönlichen Wunschstore. Kein View
besitzt einen zusätzlichen Reconciler. Das injizierbare
`MovieNightNotificationClient`-Protokoll umfasst tatsächliche Settings,
Pending-/Deliveredreads, Add und gezielte Removes. Der Liveadapter verwendet
UNUserNotificationCenter hinter der bestehenden Runtimegrenze. Isolierte Tests
verwenden kontrollierbare lokale Fakes einschließlich gehaltener, nicht
kooperativ abbrechbarer Systemoperationen.

Jeder verwendete Plan folgt einem frischen persönlichen Read und bestätigtem
Write/Read-back seiner nötigen Übergänge. Der Quellenledger wird ebenfalls vor
OS-Anwendung bestätigt. Ein gespeicherter Wunsch ist weder Addannahme noch
Pendingnachweis. `successfulAdds` belegt nur tatsächlich erfolgreich
zurückgekehrte Addoperationen. `confirmedPending` mit Beobachtungszeit belegt
einen tatsächlich gelesenen exakten Request. Ein verlorener Addcallback kann
über Pending wiedererkannt werden, ohne einen Addbeleg zu erfinden. Keiner der
Belege garantiert Zustellung oder berechtigt zu neuem UI-Handeln.

Der Reconciler führt höchstens eine Mutation gleichzeitig aus. Neue Auslöser
ersetzen höchstens einen wartenden zusammengeführten Planauftrag. Alte Adds und
Removes laufen tatsächlich aus, bevor der neueste Sollstand angewendet oder
die alte Wirkung kompensiert wird. Removes benötigen einen Abwesenheitsread;
unbestätigte entfernte IDs sperren neue Adds. Eine veraltete Entfernung kann
daher keinen späteren eigenen Add unter derselben ID treffen. Auch ältere
widersprüchliche Payloads werden vor Ersetzung gezielt entfernt und bestätigt.
Fehler bleiben im lesbaren Systemzustand. Pro äußerem Auslöser gibt es höchstens
zwei Abgleichdurchgänge; keinen dauernden Timerloop.

Die Request-ID ist jetzt SHA-256 über kanonisch längenpräfixiertes Schema,
Gruppe, Event und recipientID. Choice-/Termin-/Nachrichtenwechsel benutzen
dieselbe logische ID. Choice-ID, Schedulegeneration und vollständiger Termin
bleiben strikt versionierte Payloadwerte und werden unabhängig von der ID
geprüft. Nur strikt erkannte eigene Requests im engen Namespace dürfen entfernt
oder ersetzt werden. Unbekannte Payloadversionen/Requests, fremde IDs und
`ff.act.` bleiben unverändert und reduzieren das PR-2-Appbudget von 32.

Der Trigger ist einmalig, vollständiges Datum im gregorianischen Kalender mit
festem UTC-Bezug, ohne Wiederholung. Der absolute Auslöser folgt kanonischen
Terminmillisekunden minus genau 1.800/7.200/86.400 Sekunden. Vergangene Auslöser
werden nicht nachgeholt. Zeit und tatsächlicher Fremdbestand werden auch nach
gehaltenem OS-IO geprüft; Kapazitätszurückstellung erhält den Wunsch.

### Quellen und Lebenszyklus

Storecallbacks ergänzen Publisher an tatsächlichen Read-/Mutationsgrenzen.
Mitgliedsreadbelege enthalten tatsächliche Serverwerte mit bereits angenommenen
lokalen Mutationen, niemals bloß die bei leerem Read erhaltenen/gequeue-ten
UI-Seeds. Erfolgreiche Nightdeltas bestätigen die bestehende Basis; erhaltende
Legacyvollreads bestätigen nur tatsächlich gelesene Quellen. Fehlende Quelle
ist ohne Tombstone missingFacts. Lokale Termin-/Status-/Antwort-/Abschlussänderungen
reagieren vor Cloud-ACKs. Endfakten werden vor Wiederöffnen/Wiedereinfügen
dauerhaft übernommen. Quellenänderungen werden vor unmittelbaren UI-Wechseln
synchron als bestätigte persönliche Checkpoints gesichert.

`reminderSources-v1.json` enthält nur kleine persönliche Scheduling-Signaturen
und die Account-Pausengrenze. Andere Gruppen und Profile verwenden ihre
ausdrücklichen gespeicherten Wünsche und zuletzt tatsächlich bestätigten
Signaturen unter weiterhin bestätigtem Gruppenbezug; UI-Abwesenheit ist kein
Löschgrund. Neue widersprüchliche Fakten oder ungeklärte Readgrundlagen
entwerten alte Signaturen. Keine Eventsammlung und kein Allgruppen-Cloudscan
entstehen. Unbekannte oder beschädigte persönliche Dateien bleiben unverändert
und blockieren neue Systemplanung.

Gruppen-/Profilauswahl entwertet UI-Leases, überträgt aber keine Wünsche.
Runtime-, Account- und Routinggrenzen entwerten laufende Rechte. Tatsächlicher
Accountwechsel sichert eine dauerhafte Pause vor neuer Anwendung; ursprüngliche
Wünsche benötigen wieder passenden bestätigten Zugriff und frische Event-/
Antwort-/Mitgliedsbelege. Weder Discoveryrequest noch Runtime- oder Routing-UUID
wird als persistente Account-ID gespeichert. Fehlendes Konto und Einschränkung
sind Pausegründe, kein erfundener endgültiger Gruppenaustritt.

Lokale Fakten, erfolgreiche zentrale Reads, Appaktivierung, relevante Uhr- und
Zeitzonenereignisse sowie Berechtigungszustandsänderungen reihen Abgleich ein.
Die vorhandene `appRefresh.didComplete`-Closure behält zuerst Pushfreigabe und
anschließend bestehende Completion-/Poll-Recovery; ergänzt wird ein nicht
abgewarteter Reminderauftrag ohne weiteren Refresh. Pflichtreads warten keine
OS-Mitteilungsarbeit ab. Ohne neue Ausführung/frische Daten sind fremde
Offlineänderungen nicht garantiert rechtzeitig bekannt.

### Bestehende Berechtigungsverantwortung

`NotificationsPermissionManager` behält bisherigen Bootstrap, denselben
Delegate, ursprüngliche Einmal-Dialogpolitik und APNs-Registrierung. Injizierte
ausdrückliche UI-Autorisierung teilt laufende Requests. Die spätere Oberfläche
darf sie nur nach Nutzeraktion aufrufen. Settingsreads unterscheiden authorized,
provisional/ephemeral, denied, notDetermined und temporären Lesefehler. didRequest
ist historische Bootstrappolitik, kein Berechtigungsbeleg. Veraltete Reads
verlieren auch ihre Rückgaberechte gegenüber Verbrauchern.

Neue isolierte Tests prüfen diese Grenzen ohne echte Berechtigungsdialoge,
Cloudkonto oder geänderte Systemeinstellungen. Native Erfolge werden erst nach
tatsächlicher lokaler Ausführung bestätigt; Paketvalidierung steht separat.

## Umfang PR 2/5: dauerhafte Wünsche und vollständiger reiner Planer

Historischer Anschlussstand PR 2. PR 1 bleibt vollständig erhalten.
PR 2 implementiert die funktionale lokale Wunschannahme, Quellenzustände,
Generationstransitionen, Payloadbindung und begrenzte Sollplanung. Produktive
Reminderoberfläche, Berechtigungen, UNUserNotificationCenter und tatsächliche
Systemregistrierung/Lifecycle folgen in PR 3–5. Es gibt weder Dummy-OS-Dienst
noch einen als Zustellung ausgegebenen Speichervorgang.

### Persönlicher Wunsch und lesende Zulassung

`MovieNightReminderKey` besteht aus ursprünglicher Gruppe, Mitglieds-UUID und
Event-ID. Nur eine Wahl je Schlüssel ist aktuell: Aus, 30 Minuten, 2 Stunden
oder 24 Stunden vorher. Zeiten sind verstrichene Dauern vor dem kanonischen
Start: 1.800, 7.200 beziehungsweise 86.400 Sekunden. Kein Kalender-Save, keine
Teilnahmeantwort und keine Abstimmung erzeugt eine Erinnerung. Eine
Präferenzmutation verändert keine Teilnahme, Planung, Sichtung oder Bewertung.
`CurrentUserIdentityStore`, Namen und `reviewerID` bestimmen keinen Empfänger.

Alle neuen Aufträge benötigen genau zum bestätigten lokalen Commit eine
aktuelle `MovieNightReminderAdmission` für denselben Schlüssel. Die eigene
monotone Reminderlease übernimmt PR-1-Lesegrenzen über
`MovieNightCalendarReadAccess`, vollständigen `MovieRatingWriteContext`,
ausgewählte tatsächliche UUID, Gruppen-/Profil-/Storeaktivierung,
Refreshsitzung, Discovery-Runtime und Routingrevision. Quelle und tatsächliche
Mitglieder-/Antwortbasis müssen unverändert sein. Ein Kalenderleaseadapter
verlangt zusätzlich einen bei der Prüfung aktuellen Faktenresolver und
vergleicht die vollständigen gelieferten Fakten damit. Keine Zulassung beruht
auf CloudKit-Schreibrechten oder einem globalen best-effort-Namen.

Zum Aktivieren beziehungsweise Ändern auf einen aktiven Vorlauf müssen aktuelle
Quelle und PR-1-Eligibility einen konkreten zukünftigen geplanten/festgelegten
Abend bestätigen. Für Ausschalten reicht der aktuelle persönliche Lesekontext;
die Reminderlease fordert dafür keine Planbarkeit und erlaubt beispielsweise
Vorschläge, vergangene oder abgesagte Quellen. Persistierter Wunsch und
Annahmebeleg sind keine flüchtigen UI-Rechte. Normale Profil-/Gruppenwechsel
entwerten die Lease, übertragen und löschen aber keine Wünsche. Mehrere
ausdrücklich gesetzte UUID-Wünsche bleiben auf demselben Gerät erhalten.
Lesbare Empfänger-/Gruppenlabels der Requests enthalten Namen und ursprüngliche
Kennungen; die Payload enthält stets die vollständige Empfänger-UUID.

### Bestätigte lokale Annahme und Fehler

`MovieNightReminderPreferenceStore.shared` ist der gemeinsame Besitzer aller
Fenster. Injizierbare `MovieNightReminderPersistence`-Adapter lesen/schreiben
eine eigene JSON-Datei unter
`personalPlanning/reminderPreferences-v1.json`. Runtimefreigabe geht dem
Livepfad voraus und wird bei jedem Zugriff erneut geprüft. Isolierte Shared-
Konstruktion verwendet nur Speicher. Konstruktion und fehlender Read legen
keinen Ordner an. Die PR-1-Kalenderhistorie bleibt getrennt bytegleich erhalten.
Keine Daten gelangen in MovieNightLocalPersistence, RatingDraftStore,
Cloudrecords, Gruppenaktivität oder eine zweite Filmsammlung.

`set` und `reconcile` sind abwartbar. Die jeweilige MainActor-Transaktion
enthält intern keine Suspension: frischer Read, aktuelle Zulassung, Änderung,
atomarer Write, identischer bestätigter Read-back. Damit werden konkurrierende
Fensteränderungen am gemeinsamen Besitzer geordnet. `snapshot` liest ebenfalls
frisch und wirft bei Fehlern. Eine fehlende Datei ist ein leerer Bestand;
unlesbare, unbekannte oder semantisch widersprüchliche Daten sind es niemals.
Alle gespeicherten Hüllen, Versionen und verschachtelten bekannten Feldmengen
werden geprüft. Unbekannte Zusatzfelder und zukünftige Versionen verhindern
Writes und bleiben unverändert. Injektionsadapter können Reads, Writes und
Read-back unabhängig scheitern lassen.

Ein Write kann bereits angekommen sein, obwohl dessen Read-back scheitert.
Deshalb wird kein optimistischer neuer Stand publiziert und kein Plan
zurückgegeben. Der nächste Zugriff liest erneut. Stabile Operations-IDs und
das kleine bestätigte Annahmejournal erkennen exakte Retries; dieselbe ID mit
anderem Inhalt ist ein Konflikt. Identischer Retry liefert nur seinen
ursprünglichen Beleg und ändert einen inzwischen neueren Wunsch nicht. Dafür
werden keine neuen UI-Rechte behauptet. Ein neuer Auftrag mit unverändertem
Wert behält Choice-ID und Generation. Echte Vorlaufänderung, Aus→An und
ausdrückliche erneute Aktivierung nach Beendigung verwenden eine neue Choice-ID.
Historische Annahmen, ihre Ursprünge und der aktuelle Schlüssel müssen
konsistent sein. Kalenderübernahmebelege verleihen keinerlei Reminder-Opt-in.

### Autoritative Quelle, Blockierung, Pause und Beendigung

Der Planer bekommt ausschließlich Werte. `MovieNightReminderSourceFacts`
bedeutet eine aktuelle autoritativ bekannte Event-/Antwort-/Mitgliederbasis;
die Projektionsfunktion verlangt einen ausdrücklichen vollständigen Read oder
notLoaded/partial/temporary. Fehlende erforderliche Fakten, doppelte Quelle,
unlesbare Planung/Festlegung und unlesbarer Abschluss erhalten eigene
blockierte Zustände. Ein fehlendes Event ohne expliziten Löschbeweis ist
missingFacts, kein Tombstone. Ein unvollständiger Read mit leerer Mitgliederliste
ist kein bestätigter Mitgliedsverlust.

Die wirksame Planung stammt aus `MovieNightEffectiveResponses.status`.
Automatische Planung und gültige ausdrückliche Festlegung sind gleichwertig
planbar. Offene eigene Teilnahme ist erlaubt. Die eigene aktuelle Antwort
wird mit derselben Termin- und Vorrangregel wie die gemeinsame Projektion
ermittelt: passende aktuelle Antwort vor einer neueren alten Terminantwort.
Eine gültige eigene Absage pausiert, eine alte Absage tut das nicht. Kein
Planungsschritt erzeugt eine stellvertretende Zusage.

Verschobene Termine folgen dem bestehenden persönlichen Wunsch. Ein erneut
offener Vorschlag pausiert bis zu neuer Planung/Festlegung, ohne Teilnahme zu
bestätigen. Film, Notiz oder Anzeigename dürfen Nachrichtendaten aktualisieren,
ohne ein neues Opt-in zu erfinden. Ein bestätigter Cancel, lesbarer Abschluss,
ausdrückliches Aus, bestätigte Entfernung, bestätigter Mitglieds- oder
Gruppenzugriffsverlust beendet die passende Wahl dauerhaft. Wiedereinfügen
derselben UUID oder Wiederöffnen reaktiviert sie nicht. Ein neues ausdrückliches
Aktivieren benötigt aktuelle Rechte und neue Choice/Generation.

Die bisherige Storecache-Erhaltung ist ausdrücklich kein Quellenbeweis:
Legacy-Eventvollreads erhalten lokale Quellen; Mitgliederreads können lokale
Mitglieder beziehungsweise Seeds erhalten. Arraylängen allein dürfen deshalb
keine Autorität begründen. Der spätere Lifecyclebesitzer muss echte bestätigte
Read-/Delta-/Verlustgrenzen geordnet an `reconcile` liefern, Endfakten vor
späteren Wiedereinfügungen dauerhaft annehmen und flüchtige UI-Wechsel davon
trennen. Ein nie gelieferter Zwischenzustand lässt sich aus einem wieder
identischen Endsnapshot nicht rekonstruieren. PR 2 startet keine zusätzliche
Refreshkaskade und schließt keine ungeprüften Storeanschlüsse an OS-Aktionen an.

### Generation, Zeitplanung und tatsächliche Systembelege

`MovieNightReminderPlanner(now:)` ist Sendable und rein: keine Stores,
Dateien, Cloud-, Timer- oder OS-Aufrufe. Der injizierte Zeitpunkt gehört zum
Wert. Ein kleines `MovieNightReminderEvidence` mit Statusgrund, Nachricht und
vollständigem `MovieNightTermIdentity` bildet den Schedulingcheckpoint.
Terminrevision und kanonische Millisekunden werden verwendet, niemals
`updatedAt`. Reine Neuabgleiche erzeugen weder Zufalls-ID noch neue Generation.
Jede echte Checkpointänderung erhöht die haltbare Generation, einschließlich
Pause→Fortsetzung, Quellen-/Nachrichtenänderung und Terminrückwechsel. A→B→A
kann deshalb keine alten Zustellbelege wieder gültig machen. Überlauf sperrt.

Nur `fireDate > now` erzeugt einen gewünschten Request. Gleichheit, vergangener
Auslöser oder vergangener Start führen zu leadElapsed beziehungsweise
startPassed. Es gibt keine sofortige Nachholmitteilung beim nächsten Start.
Die Zustände gespeicherter Wunsch, ready, pausiert/blockiert, Vorlauf verstrichen
und Kapazitätszurückstellung bleiben getrennt. Keiner davon ist eine
Systemregistrierung. Beendete Choices behalten einen konsistenten terminalen
Checkpoint; beschädigte widersprüchliche Endmarker sperren statt wiederzubeleben.

Der enge Namespace lautet
`de.marcfechner.the-movie-club.personal-night-reminder.v1.`.
Die Request-ID ist SHA-256 über kanonisch längenpräfixierte Identitätsfelder.
Payloadschema 1 bindet Gruppe/Event, recipientID, Choice-ID, Schedulegeneration
und vollständigen Termin. Strikte Decoder lehnen unbekannte Versionen, Felder
und fremde Terminbindungen ab; `reviewerID` ersetzt kein recipientID.
`MovieNightReminderDeliveryReceipt` hat ein eigenes Schema 1, Payload,
Request-ID und Bestätigungszeitpunkt. Nur ein künftiger tatsächlich erfolgreicher
Systemadapter darf einen solchen Beleg erzeugen. Die Modelle definieren die
Prüfgrenze; PR 2 schreibt keine Zustellbelege und behauptet keine Zustellung.

Der gewünschte Systemplan umfasst höchstens 32 eigene offene Erinnerungen,
früheste Auslösezeit zuerst, dann stabiler Gruppe/Mitglied/Event-Schlüssel und
Request-ID. Bereits ausstehende fremde Requests reduzieren diese vorsichtige
Appgrenze bis auf null; 32 ist keine behauptete OS-Garantie. Fremde Requests
werden weder geändert noch zur Löschung ausgegeben. Überzählige Wünsche
bleiben gespeichert und erhalten `deferredByCapacity`, damit die spätere
Oberfläche sie erklären und ein späterer Abgleich sie berücksichtigen kann.
Kapazitätsänderung allein erzeugt keine neue Choice/Schedulegeneration.

### Prüfung PR 2

Isolierte Tests unter `MovieNights/PersonalPlanning` prüfen Vorlaufgrenzen,
Sommerzeit in beiden Richtungen, lokale Zeitzonenformatierung, Vergangenheit,
gemeinsame Statusprojektion, aktuelle/alte Antworten, Termin-/Quellenrundläufe,
Endmarker, unbekannte Daten, Nachrichtenupdates, Payload-/Belegbindung und
32er-Appbudget. Speicherprüfungen umfassen Neustart, parallele Änderungen,
idempotente Retries, Read-/Write-/Read-back-Fehler, fremde Versionen/Felder,
semantische Schäden und erhaltene Kalenderhistorie. Eine reale isolierte
Domainfixture prüft unveränderte Film-/Rating-/Teilnahme-/Night-/Queuezustände
bei Präferenzwrites. Tests verwenden keine produktiven Ressourcen oder
veränderten Systemeinstellungen. Native Ergebnisse bleiben ohne tatsächlichen
Swift-/Xcode-Lauf offen; die Lieferung benennt ausgeführte Paketchecks separat.

## Umfang PR 1/5: bewusste Kalenderkopie

Ein aktuell ausgewähltes tatsächliches Gruppenmitglied kann einen geeigneten
Filmabend im nativen iOS-Kalendereditor persönlich übernehmen. Der persönliche
Aktionsbereich liegt in den Filmabenddetails und ist unabhängig vom Menü des
Vorschlagenden. Die eingebettete Clubroute und das Kalender-Detailsheet verwenden
denselben Ablauf auf den dauerhaft vorhandenen Domain-Stores.

Die Übernahme erstellt eine neue persönliche Kalenderkopie. Gruppenabend,
Antworten, Filmplanung, Abschluss, Bewertungen und Cloudqueues werden dadurch
nicht geschrieben. Es gibt keine automatische Synchronisierung, keinen
Rückimport und kein duplikatfreies Aktualisieren eines früheren Kalendereintrags.
Eine erneute Übernahme wird ausdrücklich als weitere Kopie bezeichnet.

## Gemeinsame Eligibility und eigene lesende Zulassung

`MovieNightCalendarEligibility` verlangt genau ein Event der ursprünglichen
Gruppe mit der ursprünglichen Event-ID, einen zukünftigen tatsächlichen Start,
fehlendes `completionPayload` sowie lesbare Planung und Festlegung. Auch ein
unlesbarer oder unbekannter Abschlussumschlag sperrt: Seine bloße Anwesenheit
ist maßgeblich. Ein beschädigter Planungs- oder Schedulingumschlag wird nicht
als fehlende optionale Information behandelt.

Der wirksame Status kommt aus `MovieNightEffectiveResponses`. Automatische
Planung durch die aktuellen gültigen Zusagen und ausdrückliche Festlegung sind
zulässig. Aus einer unbekannten Mitgliederbasis wird keine Einstimmigkeit
erfunden. Offener Vorschlag, Absage, Vergangenheit, bereits erfolgter Abschluss,
fehlende oder mehrdeutige Originalquelle sperren die Übernahme.

Diese persönliche Kopie benötigt weder Vorschlagendenrechte noch einen
CloudKit-`readWrite`-Nachweis. `MovieNightPlanningAuthority.verifyAccess`, die
bestehenden Schreibpermits und das gemeinsame `actionsDisabled` werden nicht
als Kalenderzulassung verwendet. `MovieNightCalendarReadAccess` bewertet den
aktuellen Discoverystand getrennt: bestätigtes fehlendes Konto, Einschränkung,
fehlende Gruppe oder verweigerter Zugriff sperren. Ein vorübergehender
Cloud-/Netzfehler allein beweist keinen bestätigten Mitgliedschaftsverlust.
Die tatsächlich bekannte aktuelle Mitglieds-UUID muss weiterhin zur Gruppe
gehören.

## Ursprünglicher Kontext und monotone Eventlease

Vor der Präsentation wird eine eigene `MovieNightCalendarReadLease` auf dem
dargestellten Event und seiner Terminidentität angelegt. Sie bindet ursprüngliche
Gruppe, vollständigen `MovieRatingWriteContext`, ausgewählte Mitglieds-UUID,
Profilaktivierung, Nightstore-Aktivierung und Refreshsitzung. Bei vorhandener
Discovery bindet sie zusätzlich Runtime- und Routingrevision. Der aktuelle
Mitgliederbestand muss weiterhin die ausgewählte UUID enthalten und zur
erfassten Basis passen.

Die Quelle wird erneut aus genau derselben Gruppe aufgelöst. Vollständiger
Eventstand, Terminrevision, tatsächlicher Start und gemeinsame Eligibility
müssen zum dargestellten Quellstand passen. Relevante Quellenpublikationen,
Antwortänderungen mit Eligibilityverlust, Entfernen/Wiedereinsetzen sowie
Profil-/Gruppen-/Aktivierungsrundläufe entwerten die Lease dauerhaft. Ein
Rückwechsel belebt sie nicht wieder. Neue Übernahmeversuche benötigen eine neue
Lease. Die Storeanschlüsse für Aktivierungs-/Refreshwechsel bleiben rein
lesende Entwertungsgrenzen; sie erzeugen keine Gruppenmutation.

Die Lease ist kein Schreibpermit und verspricht keine atomare Prüfung zwischen
Gruppenquelle und Betriebssystemkalender. Insbesondere kann The Movie Club
nicht jeden Speichervorgang innerhalb des bereits geöffneten Systemeditors
noch einmal vor dessen externer Annahme abfangen.

## Vorbefüllung und Betriebssystemgrenze

`MovieNightCalendarSource` hält den übernommenen Quellstand.
`MovieNightCalendarDraft` erzeugt einen verständlichen Titel mit Filmabend und
optionalem vorgeschlagenem Film, den tatsächlichen bekannten Start, Gruppenbezug
und vorhandene Notiz. Das Ende nach zwei Stunden ist ausdrücklich ein im
Systemeditor veränderbarer Vorschlag. Das Eventmodell enthält keine geplante
Endzeit und keinen geplanten Ort. Filmlaufzeit, `completion.location` und
Notiztext werden nicht als Dauer oder Ort ausgewertet. Ortsfeld und App-URL
bleiben leer.

Die persönliche Kopie und die fehlende automatische Änderungsübernahme werden
vor der Übergabe knapp erklärt; der vorbefüllte Notiztext wiederholt diese
Grenze. Der Nutzer entscheidet im Systemeditor über Änderungen, Kalenderwahl,
Speichern und Abbrechen.

Das unveränderte Deploymenttarget ist iOS 26.0. Laut Apples offizieller
[EventKit-/EventKitUI-Anleitung](https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui)
kann `EKEventEditViewController` ab iOS 17 neue Einträge ohne Kalenderfreigabe
anlegen. Deshalb gibt es hier keinen Berechtigungsrequest, keinen direkten
`EKEventStore.save` und keine zusätzlichen Kalenderberechtigungsschlüssel.
Der Editor arbeitet außerhalb des Appprozesses. Seine gemeldete Save-Aktion
ist die Ergebnisgrenze; die App liest nicht über nachträgliche Controller- oder
Kalenderidentifier aus, was der Nutzer tatsächlich geändert hat.

## Token, Modalbesitz und tatsächliches Sheetende

Ein `MovieNightCalendarPresentationModel` besitzt genau einen laufenden Versuch.
Doppeltaps erzeugen weder einen zweiten Adapter noch einen zweiten Editor.
Die injizierbare Factory erzeugt erst bei tatsächlicher Übergabe eine Session.
Die Livefactory prüft vor EventKitkonstruktion `DataSafetyRuntime`; Tests und
Previews verwenden injizierte ressourcenfreie Sessions.

Session, EventStore, Controller, Delegate und Präsentationsbesitzer bleiben
bis zur tatsächlichen Abschlussgrenze erhalten. `MovieNightCalendarEditorResultRelay`
liefert höchstens ein Ergebnis mit genau dem ursprünglichen Token. Ein alter
Delegate darf keine neuere Präsentation schließen. Kontext-/Quellenverlust
entwertet die Lease und fordert das Schließen des eigenen Presenters an.
Ressourcenfreigabe und weitere Navigation folgen dem tatsächlichen
`sheet.onDismiss`, niemals `onDisappear`.

Der Kalender reserviert seinen Handoff-Besitz mit `isPresented: false`, bevor
sein Sheet publiziert wird. Der neue optionale Parameter von
`AppRatingHandoffCoordinator.register` behält für alle bisherigen Aufrufer
`true` als Standard. Der Representable meldet die tatsächliche Montage bereits
in `makeUIViewController`; diese Meldung ändert keine publizierten Viewzustände.
`onAppear` prüft anschließend Token, Kontext und gültigen Handoff-Besitz erneut.
Damit ist auch die Grenze zwischen publiziertem und tatsächlich montiertem
Editor ausdrücklich erfasst.

`cancelUnpresented` darf ausschließlich eine nie montierte Reservierung lösen.
Es bestätigt kein erfundenes Sheetende. Sobald der Editor montiert wurde,
bleiben Besitzer und Session bis zu seinem tatsächlichen `onDismiss` bestehen.
Ein neuer Navigationswunsch während der noch unmontierten Reservierung darf
deshalb keinen unmöglichen Dismisscallback abwarten; ein montierter Editor darf
diesen Abschluss dagegen nicht überspringen.

Die Übergabe verwendet die bestehende `AppRatingHandoffCoordinator`-Grenze mit
den vorhandenen Ratingcheckpoints. Das innere Kalendereditorende bleibt vom
äußeren Kalender-Detailsheetende getrennt. Der äußere Host bleibt während des
eigenen Editorabschlusses erhalten; anschließend dürfen die vorhandenen
Rating-/Filmweiterleitungen nur nach ihrem tatsächlichen Sheetende fortfahren.
Wenn globale Navigation wartet, verschiebt der `finishHandoff`-Anschluss die
Freigabe über das innere Editorende hinaus bis zum echten äußeren
`detailDidDismiss`. Weder der Montagecallback noch das Ende des inneren Editors
behauptet damit das Ende des noch sichtbaren äußeren Detailsheets.
Die fünf Tabs, Domainbesitzer, Navigation, Entwürfe und Syncqueues bleiben
erhalten. Eine konkurrierende persönliche Modalnavigation wird nicht eröffnet.

## Persönliche lokale Übernahmehistorie

`MovieNightCalendarSaveReceipt` bindet ein Ergebnis an den ursprünglichen Token,
Quellstand und persönlichen Schlüssel. Ausschließlich `.saved` erzeugt einen
Historieneintrag. Cancel, fehlender Callback, bloßes Präsentieren oder Schließen
sind kein Save. Ein tatsächlich noch gemeldeter später Save kann zum
ursprünglichen Mitglied erfasst werden; ein inzwischen anderes Profil erhält
dadurch keine Erfolgsmeldung und keine neuen Präsentationsrechte.

`MovieNightCalendarHistoryStore` ist prozessweit geteilt und vollständig
injizierbar. Er hält den letzten bestätigten Übernahmebeleg je Gruppe,
Mitglieds-UUID und Event-ID mit übernommenem Event-/Termin-/Gruppenquellstand
und Zeitpunkt. Die kleine persönliche Ablage liegt als eigene atomar geschriebene
JSON-Datei unter `GroupScopedStorage.applicationSupportRootURL()` im Pfad
`personalPlanning/calendarHistory-v1.json` und gelangt weder in Night-Snapshots
noch in Cloudqueues. Die isolierte Sharedkonstruktion erzeugt ausschließlich
eine ressourcenfreie Speicherablage. Der Livepfad wird erst nach Runtimefreigabe
aufgelöst; die Dateipersistenz prüft diese Grenze vor jedem Zugriff zusätzlich.
Konstruktion und Reads einer fehlenden Datei erzeugen keine Verzeichnisse.

Erst erfolgreicher atomarer Dateiwrite mit anschließend bestätigtem Read-back
publiziert einen bestätigten neuen Historienstand. Fehlende Historie ist von
unlesbarer Historie zu unterscheiden; korrupte oder unbekannte Versionen dürfen
nicht als leer überschrieben werden. Nach Schreib-/Read-back-Fehler wird beim
nächsten Zugriff erneut gelesen, weil ein Write bereits angekommen sein kann.

Ein externer Kalender-Save mit anschließendem lokalen Historienfehler bleibt
ein externer Save. Die Rückmeldung unterscheidet beide Ergebnisse ausdrücklich:
im Kalender gespeichert, lokale Historie nicht bestätigt. Es wird weder ein
Kalenderfehler noch ein Rollback des Kalendereintrags behauptet.

Die Oberfläche zeigt „Zuletzt übernommen …“ und eine ausdrückliche erneute
Kopie. Bei unlesbarer Historie bleibt das Duplikatrisiko sichtbar. Der Beleg
ist kein Nachweis, dass der frühere Kalendereintrag noch existiert. Es gibt
keinen Kalenderread, keine Suche nach dem Eintrag und keinen Identifierbeweis.

## Prüfung und Anschluss PR 2

Neue isolierte Tests unter `filmfreaksTests/MovieNights/PersonalPlanning`
prüfen Eligibility, Vorbefüllung, persönliche Zulassung, monotone Lease,
Editorergebnisse, Token-/Doppeltapgrenzen und Historienpersistenz. Kontrollierte
Sessions öffnen keinen echten Kalender; lokale Fixtures verwenden keine
Liveumgebung, produktiven Defaults oder Clouddienste. Gerätesprache und
Systemeinstellungen werden nicht geändert. Bestehende Planungs-, Completion-,
Ratinghandoff- und Navigationsregressionen bleiben erhalten.

Native Builds, Swift-/UI-Tests und Geräteabnahme wurden hier ohne Xcode/Swift
nicht ausgeführt. Tatsächlich ausgeführte Quell-/Paket-/Installerprüfungen
gehören in `VALIDATION.md` des Lieferpakets. Das unveränderte Scheme und die
bestehende Suite bleiben die native Abnahmegrenze.

PR 2 darf die gemeinsame fachliche Eligibility und die persönliche lesende
Kontextbindung für App-Erinnerungen wiederverwenden. Erinnerungsregistrierungen,
deren persönliche Persistenz, Berechtigungen und Lebenszyklus bleiben eigene
Anschlüsse. Kalenderbelege sind keine Erinnerungsregistrierungen und verleihen
keine Schreib-/Benachrichtigungsrechte. Dieser PR implementiert keine
App-Erinnerungen, keine Benachrichtigungssynchronisierung und keinen Scheduler.
