# TMC-KALENDER – PR 1/5

Geplante und ausdrücklich festgelegte zukünftige Filmabende können durch jedes
aktuelle Gruppenmitglied bewusst als persönliche Kalenderkopie übernommen
werden. Ein eigener Bereich in beiden Detailhosts erklärt die Kopie und öffnet
den vorbefüllten nativen Kalendereditor. Gruppenabend und Cloudqueues werden
dabei nicht verändert.

Die eigene lesende Zulassung verlangt den vollständigen aktuellen Kontext und
die tatsächliche Mitgliedschaft, keine Vorschlagenden- oder CloudKit-Schreibrechte.
Eine monotone Quellenlease und eindeutige Präsentationstokens schützen gegen
Doppeltaps, Profil-/Gruppen-/Terminrundläufe und alte Delegates. Die vorhandenen
Ratingcheckpoints und tatsächlichen Sheetenden bleiben maßgeblich.
Der Kalender reserviert den Presenter vor Sheetpublikation zunächst als
unmontiert. Der Representable meldet Montage ohne publizierte Viewmutation;
nur nie montierte Reservierungen dürfen ohne Dismisscallback gelöst werden.
Wartende globale Navigation beginnt erst nach dem echten Ende des Editors und
gegebenenfalls des äußeren Kalender-Detailsheets.

Titel, Start, Gruppenbezug und Notiz stammen aus der Quelle. Das Ende nach zwei
Stunden ist ein veränderbarer Vorschlag. Ort und App-URL bleiben leer. Das
unveränderte iOS-26-Target verwendet EventKitUI ohne Berechtigungsrequest,
zusätzliche Kalenderberechtigungsschlüssel oder direkten EventStore-Save.

Nur gemeldete Saves schreiben einen persönlichen lokalen Beleg. Die Oberfläche
zeigt den letzten Übernahmezeitpunkt und benennt eine weitere Übernahme als neue
Kopie. Ein Historienfehler nach externem Save wird getrennt vom Kalendererfolg
gemeldet. Die Historie bestätigt nicht die spätere Existenz des Kalendereintrags.
Ihre eigene JSON-Datei wird atomar mit Read-back geschrieben; echte lokale
Dateifehler werden weitergegeben. Der runtimegeschützte Livepfad bleibt von
Night-Snapshots und Cloudqueues getrennt. Reads fehlender Dateien erzeugen
keine Ordner; isolierte Konstruktion verwendet ausschließlich Speicherablage.

Verbindlicher Vertrag: `Contracts/MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md`.
Persönliche App-Erinnerungen bleiben PR 2–5 vorbehalten.

## Prüfstand

Neue isolierte Tests ergänzen den Bestand unter
`filmfreaksTests/MovieNights/PersonalPlanning`. Tests/Previews verwenden injizierte
Sessions und lokale Ressourcen; sie öffnen keinen echten Kalender und ändern
keine Sprache oder Systemeinstellung. Bestehende Tests werden nicht abgeschwächt.

Swift, Xcode und Simulator stehen hier nicht zur Verfügung. Native Debug-/Release-
Builds, Warnungsprüfung, neue Tests und die gesamte bestehende Unit-/UI-Suite
bleiben offen. Hier tatsächlich ausgeführte Quell-/Paket-/Installerprüfungen
stehen in `VALIDATION.md` des Lieferpakets. Es wird kein grüner nativer Testlauf
behauptet.

## Kurze native Abnahme

1. Mit unverändertem Scheme Debug und Release bauen; neue PersonalPlanningtests,
   bestehende Planung-/Completion-/Ratinghandoff-/Navigationsregressionen und
   anschließend die gesamte bisherige Unit-/UI-Suite ausführen.
2. In einer isolierten Testgruppe einen automatisch geplanten und einen
   ausdrücklich festgelegten zukünftigen Abend öffnen. Als Mitglied, das den
   Abend nicht vorgeschlagen hat, über Clubroute und Kalender-Detailsheet den
   persönlichen Bereich prüfen. Den Kalendereditor zuerst abbrechen, anschließend
   bewusst speichern. Nur der Save darf „Zuletzt übernommen …“ erzeugen.
3. Titel mit/ohne Film, wirklichen Start, Gruppe und Notiz prüfen. Ende im
   Systemeditor verändern, Ortsfeld frei lassen. Einen weiteren Save ausdrücklich
   als erneute Kopie auslösen; keine automatische Aktualisierung erwarten.
4. Offenen/abgesagten/abgeschlossenen/vergangenen Abend sowie unlesbare Planung
   und Festlegung prüfen. Mitgliedschafts-/Kontextverlust sperrt; ein temporärer
   Cloudfehler allein darf keine bestätigte Rechteentziehung vortäuschen.
5. Doppeltap, Quellenänderung, Entfernen/Wiedereinsetzen, Profil-/Gruppenrundlauf
   und neue Navigation bei geöffnetem Editor prüfen. Alter Callback darf keine
   neue Präsentation schließen oder im neuen Profil Erfolg zeigen. Bereits vom
   System angenommene Saves bleiben unabhängig vom Gruppenstand möglich.
   Zusätzlich neue Navigation unmittelbar vor Editormontage prüfen: Eine nie
   montierte Reservierung wird gelöst, ein bereits montierter Editor wartet auf
   sein echtes Ende. Beim Kalender-Detailsheet wartet globale Navigation danach
   auch dessen tatsächliches äußeres onDismiss ab.
6. Nach Save App neustarten und persönliche Historie prüfen. Injizierten lokalen
   Schreib-/Read-back-Fehler nach externem Save mit den neuen Modelltests prüfen:
   Kalendererfolg bleibt von fehlender lokaler Bestätigung getrennt. Rollback des
   Lieferpakets verändert keine Appdaten und keine persönlichen Kalendereinträge.
7. Schmales iPhone, iPad/Split View, große Schrift, VoiceOver, Hell/Dunkel und
   reduzierte Bewegung prüfen. Anschließenden Filmabendabschluss mit Ratinghandoff
   über beide Detailhosts bis zum tatsächlichen Sheetende durchspielen.

Keine CloudKit-, Projektdatei-, Scheme-, Deployment-, Signing-, Entitlement-,
Sprach- oder Concurrencyänderung ist erforderlich.

## Committext

`feat(movie-nights): add deliberate personal calendar copies via native editor`
