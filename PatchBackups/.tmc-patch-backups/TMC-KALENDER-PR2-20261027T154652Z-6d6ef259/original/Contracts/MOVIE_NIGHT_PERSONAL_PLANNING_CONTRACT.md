# Persönliche Filmabendplanung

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
